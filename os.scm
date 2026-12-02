(use-modules (gnu)
             (guix gexp)
             (harbor packages harbor)
             (harbor packages river))
(use-service-modules dbus desktop networking ssh)
(use-package-modules fonts fontutils image terminals nss)

(define harbor-river-init

  (program-file "harbor-river-init"
    #~(execl (string-append #$harbor:bin "/bin/harbor") "harbor")))

(define harbor-session-profile

  (mixed-text-file "harbor-session.sh"
    "if [ \"$(tty)\" = /dev/tty1 ] && [ -z \"$WAYLAND_DISPLAY\" ]; then\n"
    "  export WLR_NO_HARDWARE_CURSORS=1\n"
    "  exec " river "/bin/river -log-level debug -c " harbor-river-init
    " > /tmp/river.log 2>&1\n"
    "fi\n"))

(operating-system
  (host-name "harbor")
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
                (comment "harbor")
                (group "users")
                (password (crypt "harbor" "$6$harbor.vm"))
                (supplementary-groups
                 '("wheel" "audio" "video" "input" "tty")))
               %base-user-accounts))

  (packages (cons* (list harbor "bin") river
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
          (simple-service 'harbor-session etc-service-type
                          (list `("profile.d/harbor-session.sh"
                                  ,harbor-session-profile)))
          (modify-services %base-services
            (mingetty-service-type
             config =>
             (if (string= (mingetty-configuration-tty config) "tty1")
                 (mingetty-configuration
                  (inherit config)
                  (auto-login "bfh"))
                 config))))))
