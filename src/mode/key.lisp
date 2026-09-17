(defpackage #:sill/mode
  (:use #:cl)
  (:local-nicknames (#:g #:sill/graph))
  (:export
   #:key #:make-key #:parse-key #:chord #:spelled #:keysym-name
   #:sym #:ctrl #:meta #:shift #:super
   #:mode #:define-mode #:modes #:mode-named #:current-mode #:with-mode
   #:global-map #:global-set-key #:global-unset-key
   #:define-key #:undefine-key #:lookup-key #:keys-in-force #:chords-in-force
   #:press #:pending #:prefixp
   #:mode-value #:setq-mode #:setq-default))
(in-package #:sill/mode)

(defvar *interned* (make-hash-table :test 'equal :synchronized t))

(defparameter +named+
  '(("space" . "SPC") ("Space" . "SPC")
    ("Return" . "RET") ("Enter" . "RET") ("KP_Enter" . "RET")
    ("Tab" . "TAB") ("ISO_Left_Tab" . "TAB")
    ("BackSpace" . "DEL")
    ("Esc" . "Escape")
    ("Prior" . "PageUp") ("Next" . "PageDown")))

(defparameter +as-keysym+
  '(("SPC" . "space") ("RET" . "Return") ("TAB" . "Tab")
    ("DEL" . "BackSpace") ("PageUp" . "Prior") ("PageDown" . "Next")))

(defstruct (key (:constructor %key) (:copier nil))
  (sym "" :type string :read-only t)
  (ctrl nil :read-only t)
  (meta nil :read-only t)
  (shift nil :read-only t)
  (super nil :read-only t))

(defun %named (sym)
  (if (< (length sym) 2)
      sym
      (or (cdr (assoc sym +named+ :test #'string-equal)) sym)))

(defun keysym-name (sym)
  (or (cdr (assoc sym +as-keysym+ :test #'string=)) sym))

(defun make-key (sym &key ctrl meta shift super)
  (let* ((sym (%named sym))
         (id (list sym ctrl meta shift super)))
    (or (gethash id *interned*)
        (sb-ext:with-locked-hash-table (*interned*)
          (or (gethash id *interned*)
              (setf (gethash id *interned*)
                    (%key :sym sym :ctrl ctrl :meta meta :shift shift :super super)))))))

(defun parse-key (spec)
  (let ((ctrl nil) (meta nil) (shift nil) (super nil)
        (i 0) (n (length spec)))
    (loop :while (and (< (1+ i) n) (char= (char spec (1+ i)) #\-))
          :do (case (char spec i)
                (#\C (setf ctrl t))
                (#\M (setf meta t))
                (#\S (setf shift t))
                (#\s (setf super t))
                (t (return)))
              (incf i 2))
    (make-key (subseq spec i) :ctrl ctrl :meta meta :shift shift :super super)))

(defun spelled (keys)
  (format nil "~{~a~^ ~}"
          (mapcar (lambda (k)
                    (with-output-to-string (s)
                      (when (key-ctrl k) (write-string "C-" s))
                      (when (key-meta k) (write-string "M-" s))
                      (when (key-shift k) (write-string "S-" s))
                      (when (key-super k) (write-string "s-" s))
                      (write-string (key-sym k) s)))
                  (if (listp keys) keys (list keys)))))

(defun chord (spec)
  (let ((keys (remove "" (uiop:split-string spec :separator '(#\Space))
                      :test #'string=)))
    (if (and (null keys) (plusp (length spec)))
        (list (parse-key "SPC"))
        (mapcar #'parse-key keys))))

(defun sym (k) (key-sym k))
(defun ctrl (k) (key-ctrl k))
(defun meta (k) (key-meta k))
(defun shift (k) (key-shift k))
(defun super (k) (key-super k))
