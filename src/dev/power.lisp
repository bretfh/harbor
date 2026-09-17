(in-package #:sill/dev)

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
      (let ((said (sh:sh "cat ~astatus 2>/dev/null" (namestring at))))
        (cond ((search "Charging" said) :charging)
              ((search "Discharging" said) :discharging)
              ((search "Full" said) :full)
              ((search "Not charging" said) :idle)
              ((plusp (length said)) :unknown))))))

(defdevice power
  :describes "the battery, and lock suspend reboot poweroff logout"
  :refreshes 10)

(defdriver power (:needs ("systemctl" "loginctl"))
  (battery  :reads (%battery) :else 0)
  (state    :reads (%charge) :else :unknown)
  (charging :reads (eq :charging (%charge)))
  (lock     :reads "lock"     :writes (runs "loginctl lock-session"))
  (suspend  :reads "suspend"  :writes (runs "systemctl suspend"))
  (reboot   :reads "reboot"   :writes (runs "systemctl reboot"))
  (poweroff :reads "poweroff" :writes (runs "systemctl poweroff"))
  (logout   :reads "logout"
            :writes (runs "loginctl terminate-session $XDG_SESSION_ID")))

(defdriver power ()
  (battery  :reads (%battery) :else 0)
  (state    :reads (%charge) :else :unknown)
  (charging :reads (eq :charging (%charge))))
