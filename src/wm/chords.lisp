(in-package #:harbor/wm)

(defparameter +river-modifiers+
  '((:shift . :shift) (:ctrl . :ctrl) (:meta . :mod1) (:super . :mod4)))

(defparameter +buttons+
  '(("Mouse1" . #x110) ("Mouse2" . #x112) ("Mouse3" . #x111)
    ("Mouse4" . #x113) ("Mouse5" . #x114)))

(defun button-code (k)
  (cdr (assoc (mode:key-sym k) +buttons+ :test #'string-equal)))

(defclass chords ()
  ((of     :initarg :of   :reader of)
   (seat   :initform nil  :accessor seat)
   (eating :initform nil  :accessor eating)
   (bound  :initform nil  :accessor bound-of)
   (handler :initarg :handler :accessor handler :initform nil)))

(defun make-chords (of &key handler) (make-instance 'chords :of of :handler handler))

(defun usablep (c) (and c (seat c) t))

(defun mask (k)
  (loop :for (mine . theirs) :in +river-modifiers+
        :when (ecase mine
                (:shift (mode:key-shift k)) (:ctrl (mode:key-ctrl k))
                (:meta (mode:key-meta k)) (:super (mode:key-super k)))
          :collect theirs))

(defun keysym (k)
  (let ((sym (xkb:xkb-keysym-from-name (mode:keysym-name (mode:key-sym k)) '())))
    (when (and sym (plusp sym)) sym)))

(defun every-key (chords)
  (let ((all nil))
    (dolist (chord chords (nreverse all))
      (dolist (k (mode:chord chord))
        (pushnew k all :test #'eq)))))

(defun %attach (c proxy)
  (when (and c (null (seat c)))
    (setf (seat c) proxy)
    (when (of c)
      (setf (eating c)
            (ignore-errors
              (river-xkb-bindings-v1.get-seat (of c) proxy)))
      (when (eating c)
        (push (evlambda (:ate-unbound-key () (%fire c nil)))
              (wl-proxy-hooks (eating c))))))
  c)

(defun %fire (c k)
  (when (handler c) (funcall (handler c) (and k (mode:spelled (list k))))))

(defun %unbind (c)
  (dolist (each (bound-of c))
    (ignore-errors
      (etypecase (cdr each)
        (river-xkb-binding-v1 (river-xkb-binding-v1.destroy (cdr each)))
        (river-pointer-binding-v1
         (river-pointer-binding-v1.destroy (cdr each))))))
  (setf (bound-of c) nil))

(defun %bind-button (c k code)
  (let ((it (river-seat-v1.get-pointer-binding (seat c) code (mask k))))
    (push (cons k it) (bound-of c))
    (push (evlambda
            (:pressed () (%fire c k))
            (:released () nil))
          (wl-proxy-hooks it))
    (river-pointer-binding-v1.enable it)
    it))

(defun %bind-key (c k sym)
  (let ((it (river-xkb-bindings-v1.get-xkb-binding (of c) (seat c) sym (mask k))))
    (push (cons k it) (bound-of c))
    (push (evlambda
            (:pressed () (%fire c k))
            (:released () nil)
            (:stop-repeat () nil))
          (wl-proxy-hooks it))
    (river-xkb-binding-v1.enable it)
    it))

(defun %bind (c chords)
  (when (and (usablep c) (seat c))
    (%unbind c)
    (dolist (k (every-key chords))
      (let ((code (button-code k)))
        (cond (code (%bind-button c k code))
              ((of c) (let ((sym (keysym k)))
                        (when sym (%bind-key c k sym)))))))
    (g:note "~d chord~:p bound by the compositor" (length (bound-of c))))
  c)

(defgeneric eat-next (it)
  (:method ((c chords))
    (when (and (usablep c) (eating c))
      (ignore-errors
        (river-xkb-bindings-seat-v1.ensure-next-key-eaten (eating c))))
    c))
