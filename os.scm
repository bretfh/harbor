;; The sill operating system, VM shape: river as the session compositor and
;; sill as its window manager and its desktop.
;;
;;   guix system vm -L guix os.scm
;;
;; Auto-logs bfh in on tty1; the shell profile execs river with sill as its
;; init. One image: sill binds river's window management, lays the windows out,
;; and puts its own bar and panels on the same connection.

(use-modules (gnu)
             (guix gexp)
             (sill packages sill)
             (sill packages river))
(use-service-modules dbus desktop networking ssh)
(use-package-modules fonts fontutils image terminals nss)

(define sill-river-init
  ;; river -c runs this once the compositor is up.
  (program-file "sill-river-init"
    #~(execl (string-append #$sill:bin "/bin/sill") "sill")))

(define sill-session-profile
  ;; exec river on the auto-logged-in tty; everything else is a normal shell.
  (mixed-text-file "sill-session.sh"
    "if [ \"$(tty)\" = /dev/tty1 ] && [ -z \"$WAYLAND_DISPLAY\" ]; then\n"
    "  export WLR_NO_HARDWARE_CURSORS=1\n"
    "  exec " river-0.4 "/bin/river -log-level debug -c " sill-river-init
    " > /tmp/river.log 2>&1\n"
    "fi\n"))

(operating-system
  (host-name "sill")
  (timezone "Etc/UTC")
  (locale "en_US.utf8")

  (bootloader (bootloader-configuration
               (bootloader grub-bootloader)
               (targets '("/dev/vda"))))
  (file-systems (cons (file-system
                        (mount-point "/")
                        (device "/dev/vda1")
                        (type "ext4"))
                      %base-file-systems))

  (users (cons (user-account
                (name "bfh")
                (comment "sill")
                (group "users")
                (password (crypt "sill" "$6$sill.vm"))
                (supplementary-groups
                 '("wheel" "audio" "video" "input" "tty")))
               %base-user-accounts))

  (packages (cons* (list sill "bin") river-0.4
                   foot grim
                   (specification->package "font-maple-mono-nf")
                   font-dejavu fontconfig
                   nss-certs
                   %base-packages))

  (services
   (cons* (service elogind-service-type)
          (service dbus-root-service-type)
          (service dhcpcd-service-type)
          (service openssh-service-type
                   (openssh-configuration
                    (password-authentication? #t)))
          (simple-service 'sill-session etc-service-type
                          (list `("profile.d/sill-session.sh"
                                  ,sill-session-profile)))
          (modify-services %base-services
            (mingetty-service-type
             config =>
             (if (string= (mingetty-configuration-tty config) "tty1")
                 (mingetty-configuration
                  (inherit config)
                  (auto-login "bfh"))
                 config))))))
