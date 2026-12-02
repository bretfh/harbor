(in-package #:harbor/wm)

(defvar *first-click-policy* :pass)

(defparameter +activating-buttons+ '(#x110 #x111 #x112))

(defmethod wl:on-pointer-over ((w wm) over)
  (unless (eq over (pointer-over w))
    (setf (pointer-over w) over)
    (cycle w)))

(defun %wants-activation (w)
  (let ((it (pointer-window w)))
    (and (eq *first-click-policy* :activate)
         it
         (not (eq it (focused-of w)))
         (not (pointer-over w))
         (not (grabbed w))
         (not (dragging w)))))

(defun %activating-bindings (w)
  (or (activating w)
      (let ((seat (first (seats w))))
        (when seat
          (setf (activating w)
                (mapcar (lambda (code)
                          (let ((it (river-seat-v1.get-pointer-binding seat code '())))
                            (push (evlambda
                                    (:pressed ()
                                     (let ((window (pointer-window w)))
                                       (when (and (armed w) window)
                                         (g:note "first click on ~a only brings it forward" (window-app-id window))
                                         (%focus w window)
                                         (cycle w))))
                                    (:released () nil))
                                  (wl-proxy-hooks it))
                            it))
                        +activating-buttons+))))))

(defun %activation-now (w)
  (let ((wanted (and (%wants-activation w) t)))
    (unless (eq wanted (armed w))
      (let ((bindings (%activating-bindings w)))
        (when bindings
          (dolist (it bindings)
            (if wanted
                (river-pointer-binding-v1.enable it)
                (river-pointer-binding-v1.disable it)))
          (setf (armed w) wanted))))))
