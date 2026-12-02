(in-package #:harbor/kit)

(defclass app ()
  ((name       :initarg :name  :reader app-name)
   (title      :initarg :title :accessor app-title)
   (builds     :initarg :builds :accessor builds)
   (focus      :initform (g:make-cell nil) :reader focus-cell)
   (sheet      :initform (g:make-cell nil) :reader sheet-cell)
   (popover    :initform (g:make-cell nil) :reader popover-cell)
   (lines      :initform (make-hash-table :test 'equal :synchronized t) :reader lines)
   (focusables :initform nil :accessor focusables)))

(defmethod print-object ((it app) stream)
  (print-unreadable-object (it stream :type t)
    (format stream "~a" (app-name it))))

(defvar *apps* (make-hash-table :test 'equal :synchronized t))
(defvar *app* nil)
(defvar *found* nil)
(defvar *active-app* nil)

(defun %key-of (name) (string-downcase (string name)))

(defun app-named (name) (gethash (%key-of name) *apps*))

(defun apps () (loop :for it :being :the :hash-values :of *apps* :collect it))

(defun app-focus (&optional (app *app*)) (and app (g:value (focus-cell app))))

(defun %define-app (key title width height icon builds)
  (let ((it (or (gethash key *apps*)
                (setf (gethash key *apps*) (make-instance 'app :name key :title title)))))
    (setf (builds it) builds (app-title it) title)
    (dev:name-app key title :icon icon)
    (ui:create-surface key (lambda () (%build it))
                       :windowp t :visible nil :title title :width width :height height
                       :app-id key)
    it))

(defmacro defapp (name (&key title (width 640) (height 480) icon) &body body)
  (let ((key (%key-of name)))
    `(%define-app ,key ,(or title (string-capitalize key)) ,width ,height ,icon
                  (lambda () ,@body))))

(defun open-app (name)
  (let ((it (app-named name)))
    (when it (setf (ui:visiblep (app-name it)) t))
    it))

(defun close-app (name)
  (let ((it (app-named name)))
    (when it (setf (ui:visiblep (app-name it)) nil))
    it))

(defun app-open-p (name)
  (let ((it (app-named name)))
    (and it (ui:visiblep (app-name it)))))

(defun %focusable (key &key activate keys)
  (when *app*
    (push (list key activate keys) *found*)
    (equal key (g:value (focus-cell *app*)))))

(defun %focus (app key)
  (when app (setf (g:value (focus-cell app)) key)))

(defun %clicking (key does)
  (let ((app *app*)
        (does (and does (g:as-handler does))))
    (lambda ()
      (%focus app key)
      (when does (funcall does)))))

(defun %line (key &optional subject)
  (let ((app *app*))
    (or (gethash key (lines app))
        (setf (gethash key (lines app))
              (read:make-line :text (let ((v (and subject (g:value subject))))
                                      (if (stringp v) v ""))
                              :on-edit (and subject
                                            (lambda (text) (setf (g:value subject) text))))))))

(defun %overlay (part)
  (list (ui:button :class "kit-shade" :expand 1)
        part))

(defun %build (app)
  (let* ((*app* app)
         (*found* nil)
         (content (funcall (builds app)))
         (main (reverse *found*))
         (sheet (g:value (sheet-cell app)))
         (popover (g:value (popover-cell app)))
         (over nil))
    (setf *found* nil)
    (cond (sheet (setf over (%overlay (%sheet-tree sheet))))
          (popover (setf over (list (ui:button :class "kit-catch" :expand 1
                                               :on-click (lambda () (%close-popover app)))
                                    (%popover-tree popover)))))
    (setf (focusables app) (if over (reverse *found*) main))
    (apply #'ui:stack :class "kit-window" content over)))

(defun %entry (app)
  (assoc (app-focus app) (focusables app) :test #'equal))

(defun %step-focus (app by)
  (let* ((all (focusables app))
         (n (length all)))
    (when (plusp n)
      (let* ((at (position (app-focus app) all :key #'first :test #'equal))
             (next (cond (at (mod (+ at by) n))
                         ((plusp by) 0)
                         (t (1- n)))))
        (%focus app (first (nth next all)))))
    t))

(defun focus-next (&optional (app *active-app*)) (when app (%step-focus app 1)) t)
(defun focus-previous (&optional (app *active-app*)) (when app (%step-focus app -1)) t)

(defun activate (&optional (app *active-app*))
  (let ((e (and app (%entry app))))
    (when (and e (second e)) (funcall (second e))))
  t)

(defun escape (&optional (app *active-app*))
  (when app
    (cond ((g:value (popover-cell app)) (%close-popover app))
          ((g:value (sheet-cell app)) (%cancel-sheet app))))
  t)

(defun %key (chord)
  (let ((app *active-app*))
    (when app
      (if (g:value (popover-cell app))
          (%popover-key app chord)
          (let* ((e (%entry app))
                 (keys (third e)))
            (and keys (funcall keys chord)))))))

(defparameter +defaults+
  '(("TAB" . focus-next) ("S-TAB" . focus-previous) ("RET" . activate) ("space" . activate)
    ("Escape" . escape)))

(defparameter +passed+
  '("Left" "Right" "Up" "Down" "Home" "End" "DEL" "Delete"
    "C-a" "C-e" "C-b" "C-f" "C-d" "C-k" "C-u" "C-w"))

(mode:define-mode kit (mode:mode))

(dolist (chord (append (mapcar #'car +defaults+) +passed+))
  (let ((chord chord))
    (mode:define-key 'kit chord
                     (lambda ()
                       (or (%key chord)
                           (let ((fallback (cdr (assoc chord +defaults+ :test #'string=))))
                             (when fallback (funcall fallback))))))))

(defun %kit-mode-p () (eq (mode:current-mode) (mode:mode-named 'kit)))

(let ((prior mode:*unbound*))
  (setf mode:*unbound*
        (lambda (chord)
          (or (and (%kit-mode-p) (%key (princ-to-string chord)) :taken)
              (and prior (funcall prior chord))))))

(setf mode:*focused-mode*
      (let ((prior mode:*focused-mode*))
        (lambda (name)
          (if (gethash name *apps*) 'kit (funcall prior name)))))

(g:watch (g:place 'ui::keyboard-surface)
         (lambda (subject name)
           (declare (ignore subject))
           (let ((app (and name (gethash name *apps*))))
             (when app (setf *active-app* app))))
         :name 'kit-keyboard)
