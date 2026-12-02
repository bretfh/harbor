(in-package #:harbor/dev)

(defun %supply ()
  (or (first (directory "/sys/class/power_supply/BAT*/"))
      (first (remove-if-not
              (lambda (each) (probe-file (merge-pathnames "capacity" each)))
              (directory "/sys/class/power_supply/*/")))))

(defun %battery ()
  (let ((at (%supply)))
    (when at (sh:number-in (sh:sh "cat ~acapacity 2>/dev/null" (namestring at))))))

(defun %charge ()
  (let ((at (%supply)))
    (when at
      (let ((text (sh:sh "cat ~astatus 2>/dev/null" (namestring at))))
        (cond ((search "Charging" text) :charging)
              ((search "Discharging" text) :discharging)
              ((search "Full" text) :full)
              ((search "Not charging" text) :idle)
              ((plusp (length text)) :unknown))))))

(defdevice power
  :describes "the battery, and lock suspend reboot poweroff logout"
  :every 10)

(defdriver power (:needs ("systemctl" "loginctl"))
  (battery  :reads (%battery) :else 0)
  (state    :reads (%charge) :else :unknown)
  (charging :reads (eq :charging (%charge)))
  (lock     :reads "lock"     :writes (writes-line "loginctl lock-session"))
  (suspend  :reads "suspend"  :writes (writes-line "systemctl suspend"))
  (reboot   :reads "reboot"   :writes (writes-line "systemctl reboot"))
  (poweroff :reads "poweroff" :writes (writes-line "systemctl poweroff"))
  (logout   :reads "logout"
            :writes (writes-line "loginctl terminate-session $XDG_SESSION_ID")))

(defdriver power (:needs "loginctl")
  (battery  :reads (%battery) :else 0)
  (state    :reads (%charge) :else :unknown)
  (charging :reads (eq :charging (%charge)))
  (suspend  :reads "suspend"  :writes (writes-line "loginctl suspend"))
  (reboot   :reads "reboot"   :writes (writes-line "loginctl reboot"))
  (poweroff :reads "poweroff" :writes (writes-line "loginctl poweroff"))
  (logout   :reads "logout"
            :writes (writes-line "loginctl terminate-session $XDG_SESSION_ID")))

(defdriver power ()
  (battery  :reads (%battery) :else 0)
  (state    :reads (%charge) :else :unknown)
  (charging :reads (eq :charging (%charge))))
