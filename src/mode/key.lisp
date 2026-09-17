(defpackage #:sill/mode
  (:use #:cl)
  (:local-nicknames (#:g #:sill/graph))
  (:export
   #:key #:make-key #:parse-key #:chord #:spelled #:keysym-name
   #:key-sym #:key-ctrl #:key-meta #:key-shift #:key-super
   #:self-inserting
   #:mode #:define-mode #:modes #:mode-named #:current-mode #:with-mode
   #:global-map #:global-set-key #:global-unset-key
   #:define-key #:undefine-key #:lookup-key #:keys-in-force #:chords-in-force
   #:press #:pending #:prefixp #:*unbound*
   #:mode-value #:setq-mode #:setq-default))
(in-package #:sill/mode)

(defvar *interned* (make-hash-table :test 'equal :synchronized t))

;;; One table. What a chord is spelled, then every keysym that means it -- the
;;; first of which is the one to ask xkb for. Two tables kept by hand drifted:
;;; Esc spelled to Escape and Escape had no way back.

(defparameter +keysyms+
  '(("SPC"      "space" "Space")
    ("RET"      "Return" "Enter" "KP_Enter")
    ("TAB"      "Tab" "ISO_Left_Tab")
    ("DEL"      "BackSpace")
    ("Escape"   "Escape" "Esc")
    ("PageUp"   "Prior")
    ("PageDown" "Next")))

(defstruct (key (:constructor %key) (:copier nil))
  (sym "" :type string :read-only t)
  (ctrl nil :read-only t)
  (meta nil :read-only t)
  (shift nil :read-only t)
  (super nil :read-only t))

(defun %named (sym)
  (if (< (length sym) 2)
      sym
      (or (first (find sym +keysyms+
                       :test (lambda (said row) (member said row :test #'string-equal))))
          sym)))

(defun keysym-name (sym)
  (or (second (assoc sym +keysyms+ :test #'string=)) sym))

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

;;; What a chord puts in, if anything. A key with a modifier on it is a
;;; command; a key without one that stands for a single character is that
;;; character, and SPC is the space it is spelled out of.

(defun self-inserting (spec)
  (let ((keys (chord spec)))
    (when (= 1 (length keys))
      (let ((k (first keys)))
        (unless (or (key-ctrl k) (key-meta k) (key-super k))
          (let ((sym (key-sym k)))
            (cond ((string= sym "SPC") " ")
                  ((and (= 1 (length sym)) (graphic-char-p (char sym 0)))
                   (if (key-shift k) (string-upcase sym) sym)))))))))

(defun chord (spec)
  (let ((keys (remove "" (uiop:split-string spec :separator '(#\Space))
                      :test #'string=)))
    (if (and (null keys) (plusp (length spec)))
        (list (parse-key "SPC"))
        (mapcar #'parse-key keys))))

