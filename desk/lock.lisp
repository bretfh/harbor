(in-package #:harbor/user)

(defsetting lock-after-minutes 10)

(defun full-name ()
  (let* ((user (or (uiop:getenv "USER") ""))
         (entry (ignore-errors
                 (find-if (lambda (line) (eql 0 (search (format nil "~a:" user) line)))
                          (uiop:read-file-lines "/etc/passwd"))))
         (gecos (and entry (nth 4 (uiop:split-string entry :separator '(#\:)))))
         (name (and gecos (first (uiop:split-string gecos :separator '(#\,))))))
    (if (plusp (length name)) name user)))

(defstyles lock ()
  (".lock" :background-color (color :harbor))
  (".lock-wallpaper" :object-fit "cover")
  (".lock-panel" :background-color (color :paper) :border-radius "12px"
                 :border (format nil "1px solid ~a" (color :menu-edge))
                 :padding "28px 36px" :min-width "300px" :box-shadow +active-depth+)
  (".lock-initial" :background-color (color :control) :border-radius "100%"
                   :min-width "64px" :min-height "64px")
  (".lock-initial-text" :color (color :primary-ink) :font-size (px 26) :font-weight "bold")
  (".lock-name" :font-size (px 15) :font-weight "bold")
  (".lock-field" :background-color (color :field) :border (format nil "1px solid ~a" (color :edge))
                 :border-radius "5px" :padding "4px 10px" :min-height "30px" :min-width "240px"
                 :box-shadow (format nil "0 0 0 2px ~a" (color :focus)))
  (".lock-secret" :font-size (px 14) :color (color :ink))
  (".lock-hint" :color (color :muted))
  (".lock-message" :color (color :muted) :font-size (px 11))
  (".lock-message.bad" :color (color :invalid)))

(defsurface lock (:left 0 :top 0 :right 0 :bottom 0 :lock t :keyboard t)
  (let* ((name (full-name))
         (typed (lock-text))
         (message (lock-message)))
    (stack :class "lock"
           (image (namestring (wallpaper-file)) :class "lock-wallpaper")
           (center
            (column :class "lock-panel" :align :center :spacing 12
                    (stack (gap :class "lock-initial")
                           (center (label (string-upcase (subseq name 0 (min 1 (length name))))
                                          :class "lock-initial-text")))
                    (label name :class "lock-name")
                    (row :class "lock-field" :align :center
                         (if (plusp (length typed))
                             (label (make-string (length typed) :initial-element (code-char #x2022))
                                    :class "lock-secret")
                             (label "Password" :class "lock-hint"))
                         (stack :class "kit-caret"))
                    (label (or message (if (eq :checking (lock-state)) "Checking…" "Locked"))
                           :class (list "lock-message"
                                        (and message (search "didn't" message) "bad"))))))))

(defun lock-then (does)
  (lock)
  (let ((began (get-internal-real-time)) (tick nil))
    (setf tick (repeat 1/10
                       (lambda ()
                         (let ((waited (/ (- (get-internal-real-time) began)
                                          internal-time-units-per-second)))
                           (cond ((eq :locked (lock-state)) (cancel tick) (funcall does))
                                 ((or (> waited 3) (not (locked-p)))
                                  (cancel tick)
                                  (note "did not sleep: the screen never locked")))))))))

(defun idle-lock ()
  (lock-after (* 60 (lock-after-minutes))))

(add-hook *surface-up-hook* (lambda (name) (when (string= name "desktop") (idle-lock))))

(watch (place 'lock-after-minutes) (lambda (subject now) (declare (ignore subject now)) (idle-lock))
       :name 'lock-after)
