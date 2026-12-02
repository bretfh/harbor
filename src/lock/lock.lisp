(in-package #:harbor/lock)

(defvar *lock-surface* "lock")
(defvar *line* (read:make-line))
(defvar *message* (g:name-place 'lock-message (g:make-cell nil)))
(defvar *state* (g:name-place 'lock-state (g:make-cell :open)))
(defvar *idle* nil)

(defun lock-state () (g:value 'lock-state))
(defun lock-message () (g:value 'lock-message))
(defun lock-line () *line*)
(defun lock-text () (read:line-text *line*))
(defun locked-p () (not (eq :open (lock-state))))

(defun %say (state &optional message)
  (setf (g:value 'lock-state) state
        (g:value 'lock-message) message))

(defun lock ()
  (unless (locked-p)
    (read:line-clear *line*)
    (%say :locking)
    (ui:show *lock-surface*))
  t)

(defun %open ()
  (read:line-clear *line*)
  (%say :open)
  (ui:hide *lock-surface*))

(setf wl:*lock-hook*
      (lambda (event)
        (g:later
         (lambda ()
           (case event
             (:locked (when (eq :locking (lock-state)) (%say :locked)))
             (:refused (g:note "the compositor would not lock the session") (%open))
             (:unsupported (g:note "this compositor cannot lock a session") (%open)))))))

(defun %user () (or (uiop:getenv "USER") (uiop:getenv "LOGNAME") ""))

(defun try-unlock ()
  (when (member (lock-state) '(:locked :locking))
    (let ((secret (read:line-text *line*)))
      (read:line-clear *line*)
      (if (zerop (length secret))
          (%say (lock-state) "Type your password, then press Return.")
          (progn
            (%say :checking "Checking…")
            (g:later
             (lambda ()
               (if (ignore-errors (authenticate (%user) secret))
                   (%open)
                   (%say :locked "That password didn't work. Try again."))))))))
  t)

(defun %key (chord)
  (unless (eq :checking (lock-state))
    (cond ((string= chord "RET") (try-unlock))
          ((string= chord "DEL") (read:line-delete-backward *line*))
          ((member chord '("Escape" "C-u") :test #'string=) (read:line-clear *line*))
          ((string= chord "space") (read:line-insert *line* " "))
          (t (let ((text (mode:self-inserting chord)))
               (when text (read:line-insert *line* text)))))))

(defmethod wl:on-key :around ((s wl:screen) spec)
  (if (locked-p)
      (progn (wl:on-work s (lambda () (%key (mode:spelled (mode:chord (princ-to-string spec))))))
             t)
      (call-next-method)))

(defmethod wl:on-chord :around ((s wl:screen) spec)
  (if (locked-p) t (call-next-method)))

(defun lock-after (seconds)
  (let ((s (first (wl:screens))))
    (when s
      (wl:on-wayland s
                     (lambda ()
                       (wl:forget-idle *idle*)
                       (setf *idle*
                             (and seconds (plusp seconds)
                                  (wl:idle-after (wl:shell s) seconds
                                                 (lambda () (g:later #'lock))
                                                 (lambda () nil)))))))
    seconds))
