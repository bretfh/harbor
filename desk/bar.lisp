(in-package #:harbor/user)

(defparameter +mark+ (harbor-file "assets/identity/tied-darter-menu.png"))

(defsetting clock-24 nil)

(defparameter +weekdays+ '("Mon" "Tue" "Wed" "Thu" "Fri" "Sat" "Sun"))
(defparameter +months+ '("Jan" "Feb" "Mar" "Apr" "May" "Jun" "Jul" "Aug" "Sep" "Oct" "Nov" "Dec"))
(defparameter +long-weekdays+ '("Monday" "Tuesday" "Wednesday" "Thursday" "Friday" "Saturday" "Sunday"))
(defparameter +long-months+ '("January" "February" "March" "April" "May" "June" "July"
                              "August" "September" "October" "November" "December"))

(defstyles bar ()
  (".menubar" :background-image (gradient :menu-top :menu-bottom) :min-height "26px"
              :padding "0 8px")
  (".heading" :padding "0 9px" :min-height "26px")
  (".heading:hover" :background-color (color :paper))
  (".heading-text" :font-family "Nunito SemiBold" :color (color :ink) :font-size (px 12))
  (".front-app .heading-text" :font-family "Nunito" :font-weight "bold")
  (".mark" :min-width "19px" :min-height "19px")
  (".status" :padding "0 9px" :min-height "26px")
  (".spaces" :padding "0 6px")
  (".space" :min-width "18px" :min-height "16px" :border-radius "4px")
  (".space:hover" :background-color (color :selection))
  (".space.on" :background-color (color :control))
  (".space-text" :font-size (px 11) :color (color :ink))
  (".space.on .space-text" :color (color :primary-ink) :font-weight "bold")
  (".status:hover" :background-color (color :paper))
  (".status-glyph" :min-width "15px" :min-height "15px" :color (color :ink))
  (".signal" :min-width "3px" :background-color "#b8b8b8")
  (".signal.on" :background-color "#262626")
  (".gauge" :min-width "23px" :min-height "12px" :border "1px solid #262626"
            :border-radius "2px" :padding "1px")
  (".gauge-fill" :background-color "#262626" :min-height "8px")
  (".gauge-fill.charging" :background-color "#389e47")
  (".gauge-fill.low" :background-color "#d9382e"))

(defun drop (name items)
  (let ((at (clicked-place)))
    (popup name items :x (max 0 (- (if at (getf at :x) 0) 16)) :y +menu-height+)))

(defun clicked-drop (name items)
  (lambda ()
    (if (popup-open-p name) (popup-close) (drop name items))))

(defun front-app ()
  (let* ((w (current-window))
         (app (and w (window-app w))))
    (and app (plusp (length app)) app)))

(defun app-windows (app)
  (remove-if-not (lambda (w) (equal app (window-app w))) (windows)))

(defun app-menu (app)
  (let ((name (app-name app)))
    (list (cons (format nil "About ~a" name) nil)
          :separator
          (cons (format nil "Hide ~a" name)
                (lambda () (mapc #'minimize (app-windows app))))
          (cons (format nil "Quit ~a" name)
                (lambda () (mapc #'window-close (app-windows app)))))))

(defun window-menu ()
  (let ((w (current-window)))
    (append
     (list (cons "Minimize" (and w (lambda () (minimize w))))
           (cons "Zoom" (and w (lambda () (window-zoom w))))
           (cons "Close Window" (and w (lambda () (window-close w))))
           :separator
           (cons "Move to Previous Space"
                 (and w (> (current-space) 1)
                      (lambda () (window-to-space w (1- (current-space))))))
           (cons "Move to Next Space" (and w (lambda () (window-to-space w (1+ (current-space))))))
           :separator
           (cons "Switch to a Window…"
                 (lambda () (read-from "Window: " 'windows :text #'window-title
                                       :on-choose #'window-focus))))
     (when (windows) (list :separator))
     (loop :for each :in (windows)
           :collect (let ((each each))
                      (cons (let ((title (window-title each)))
                              (if (plusp (length title)) title (app-name (window-app-id each))))
                            (lambda ()
                              (if (window-minimized-p each)
                                  (restore each)
                                  (window-focus each)))))))))

(defun asking (question does)
  (lambda () (confirm question does)))

(defun show-app (name)
  (let* ((app (open-app name))
         (w (and app (find (app-title app) (windows) :key #'window-title :test #'equal))))
    (when w
      (when (window-minimized-p w) (restore w))
      (window-focus w))
    app))

(defun system-menu ()
  (remove nil
          (list (cons "Settings…" (lambda () (show-app 'settings)))
                (cons "Agents…" (lambda () (show-app 'agents)))
                :separator
                (cons "Sleep" (lambda () (lock-then (lambda () (setf (power-suspend) t)))))
                (cons "Lock Screen" (lambda () (lock)))
                :separator
                (cons "Exit Harbor" #'exit-harbor)
                (cons "Restart…" (asking "Restart this machine?" (lambda () (setf (power-reboot) t))))
                (cons "Shut Down…" (asking "Shut down this machine?" (lambda () (setf (power-poweroff) t)))))))

(defun twelve-hour (hour minute)
  (let ((h (parse-integer hour)))
    (format nil "~d:~a ~a" (if (zerop (mod h 12)) 12 (mod h 12)) minute (if (< h 12) "AM" "PM"))))

(defun clock-text ()
  (format nil "~a ~a ~d  ~a"
          (nth (clock-weekday) +weekdays+) (nth (1- (clock-month)) +months+) (clock-day)
          (if (clock-24)
              (format nil "~a:~a" (clock-hour) (clock-minute))
              (twelve-hour (clock-hour) (clock-minute)))))

(defun clock-menu ()
  (list (cons (format nil "~a, ~a ~d, ~d" (nth (clock-weekday) +long-weekdays+)
                      (nth (1- (clock-month)) +long-months+) (clock-day) (clock-year))
              nil)))

(defun wifi-in-use () (find-if (lambda (n) (getf n :in-use)) (net-wifi)))

(defun signal-bars (strength)
  (cond ((null strength) 0) ((>= strength 75) 4) ((>= strength 50) 3)
        ((>= strength 25) 2) ((plusp strength) 1) (t 0)))

(defun network-item ()
  (let ((wifi (wifi-in-use)))
    (cond (wifi
           (let ((bars (signal-bars (getf wifi :signal))))
             (row :align :end :spacing 6
                  (apply #'row :align :end :spacing 1
                         (loop :for i :from 1 :to 4
                               :collect (gap :class (list "signal" (when (<= i bars) "on"))
                                             :min-height (* 3 i))))
                  (label (getf wifi :ssid) :class "heading-text"))))
          ((net-online) (label "Wired" :class "heading-text"))
          (t (label "Offline" :class "heading-text")))))

(defun network-menu ()
  (let ((wifi (wifi-in-use)))
    (list (cons (cond (wifi (format nil "Wi-Fi: ~a" (getf wifi :ssid)))
                      ((net-online) "Wired network")
                      (t "Not connected"))
                nil)
          (cons (format nil "Connection: ~a" (net-connection)) nil)
          (cons (if wifi (format nil "Signal: ~d%" (getf wifi :signal)) "Signal: not measured") nil))))

(defun battery-p () (not (eq :unknown (power-state))))

(defun battery-item ()
  (let* ((percent (power-battery))
         (state (power-state)))
    (row :align :center :spacing 4
         (label (format nil "~d%" percent) :class "heading-text")
         (row :class "gauge"
              (gap :class (list "gauge-fill" (cond ((eq state :charging) "charging")
                                                   ((< percent 20) "low")))
                   :min-width (round (* 19 percent) 100) :expand 0)))))

(defun battery-menu ()
  (list (cons (format nil "Battery: ~d%" (power-battery)) nil)
        (cons (case (power-state)
                (:charging "Charging") (:discharging "On battery power")
                (:full "Fully charged") (t "Not charging"))
              nil)))

(defun menu-heading (text name items &optional front)
  (button :class (list "heading" (when front "front-app"))
          :on-click (clicked-drop name items)
          (center (label text :class "heading-text"))))

(defun spaces-item ()
  (let ((all (spaces-in-use)))
    (when (rest all)
      (apply #'row :class "spaces" :align :center :spacing 2
             (mapcar (lambda (n)
                       (button :class (list "space" (and (eql n (current-space)) "on"))
                               :on-click (lambda () (switch-space n))
                               (center (label (princ-to-string n) :class "space-text"))))
                     all)))))

(defsurface menubar (:left 0 :top 0 :right 0 :reserve t :visible t)
  (let ((app (front-app)))
    (row :class "menubar" :align :center
         (button :class "heading" :on-click (clicked-drop "system" (system-menu))
                 (center (image +mark+ :class "mark")))
         (when app (menu-heading (app-name app) "app" (app-menu app) t))
         (menu-heading "Window" "window" (window-menu))
         (gap)
         (spaces-item)
         (button :class "status" :on-click (lambda () (toggle-glance))
                 (center (activity-item)))
         (button :class "status" :on-click (clicked-drop "network" (network-menu))
                 (center (network-item)))
         (when (battery-p)
           (button :class "status" :on-click (clicked-drop "battery" (battery-menu))
                   (center (battery-item))))
         (button :class "status" :on-click (clicked-drop "clock" (clock-menu))
                 (center (label (clock-text) :class "heading-text")))
         (button :class "status" :on-click (lambda () (launcher))
                 (center (image (or (icon-file "system-search-symbolic"
                                               :kinds '("symbolic/actions" "symbolic/apps"))
                                    "")
                                :class "status-glyph"))))))
