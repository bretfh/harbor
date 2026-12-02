(require :asdf)
(asdf:load-system :wayflan-client)

(defpackage #:harbor/bench/pointer
  (:use #:cl #:xyz.shunter.wayflan.client))

(in-package #:harbor/bench/pointer)

(xyz.shunter.wayflan.client.scanner:wl-include
  (merge-pathnames "wlr-virtual-pointer-unstable-v1.xml" *load-truename*))

(defvar *steps*
  (with-input-from-string (in (format nil "(~a)" (or (uiop:getenv "STEPS") "")))
    (read in)))

(defvar *width* (parse-integer (or (uiop:getenv "WIDE") "1280")))
(defvar *height* (parse-integer (or (uiop:getenv "HIGH") "720")))

(defun now () (mod (floor (get-internal-real-time) (/ internal-time-units-per-second 1000)) #xffffffff))

(with-open-display (display)
  (let ((registry (wl-display.get-registry display)) seat manager)
    (push (evlambda
            (:global (name interface version)
             (cond ((string= interface "wl_seat")
                    (setf seat (wl-registry.bind registry name 'wl-seat (min version 7))))
                   ((string= interface "zwlr_virtual_pointer_manager_v1")
                    (setf manager (wl-registry.bind registry name 'zwlr-virtual-pointer-manager-v1 1))))))
          (wl-proxy-hooks registry))
    (wl-display-roundtrip display)
    (unless manager (error "no virtual pointer here"))
    (let ((it (zwlr-virtual-pointer-manager-v1.create-virtual-pointer manager seat))
          (x 0) (y 0))
      (flet ((go-to (to-x to-y)
               (setf x to-x y to-y)
               (zwlr-virtual-pointer-v1.motion-absolute it (now) x y *width* *height*)
               (zwlr-virtual-pointer-v1.frame it))
             (button (code state)
               (zwlr-virtual-pointer-v1.button it (now) code state)
               (zwlr-virtual-pointer-v1.frame it)))
        (wl-display-roundtrip display)
        (sleep 0.2)
        (loop :while *steps*
              :do (let ((step (pop *steps*)))
                    (ecase step
                      (move (go-to (pop *steps*) (pop *steps*)))
                      (slide (let ((to-x (pop *steps*)) (to-y (pop *steps*)) (from-x x) (from-y y))
                               (loop :for i :from 1 :to 20
                                     :do (go-to (round (+ from-x (* i (/ (- to-x from-x) 20))))
                                                (round (+ from-y (* i (/ (- to-y from-y) 20)))))
                                         (wl-display-roundtrip display)
                                         (sleep 0.02))))
                      (down (button (or (and (integerp (first *steps*)) (pop *steps*)) #x110) :pressed))
                      (up (button (or (and (integerp (first *steps*)) (pop *steps*)) #x110) :released))
                      (wait (sleep (pop *steps*))))
                    (wl-display-roundtrip display)
                    (sleep 0.05)))
        (sleep 0.3)
        (zwlr-virtual-pointer-v1.destroy it)
        (wl-display-roundtrip display)))))
