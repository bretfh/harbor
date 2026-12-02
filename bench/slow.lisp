(require :asdf)
(handler-bind ((warning #'muffle-warning)) (asdf:load-system :harbor/all))
(in-package :harbor/user)

(defvar *broken* nil)

(defun ms (start)
  (round (* 1000 (- (get-internal-real-time) start))
         internal-time-units-per-second))

(defun under (what took most)
  (let ((ok (< took most)))
    (unless ok (setf *broken* t))
    (format t "~&  ~:[no ~;~]~a: ~dms, and it has ~dms~%" ok what took most)
    (finish-output)
    ok))

(defun waiting (n)
  (loop :repeat 6 :collect (make-derived (lambda () (sh "sleep ~d" n)))))

(format t "~&a machine that is slow, and what it costs~%")

(let ((all (waiting 3))
      (start (get-internal-real-time)))
  (dolist (d all) (harbor/graph:later (lambda () (value d))))
  (loop :repeat 200
        :until (every (lambda (d) (harbor/graph::%memo d)) all)
        :do (sleep 0.05))
  (under "six three-second readings are read at once" (ms start) 6000))

(let ((hung (loop :repeat 5 :collect (make-derived (lambda () (sh "sleep 30"))))))
  (dolist (d hung) (harbor/graph:later (lambda () (value d))))
  (sleep 1)
  (let ((start (get-internal-real-time))
        (after (make-derived (lambda () (sh "echo after")))))
    (harbor/graph:later (lambda () (value after)))
    (loop :repeat 100 :until (harbor/graph::%memo after) :do (sleep 0.05))
    (under "a reading behind five that hang is still read" (ms start) 3000))
  (let ((start (get-internal-real-time)))
    (value (make-derived (lambda () (clock-second))))
    (under "the clock is read while they hang" (ms start) 500)))

(let ((quick nil))
  (setf harbor/mode:*run* (lambda (does) (harbor/graph:later does)))
  (global-set-key "s-1" (lambda () (sh "sleep 30")))
  (global-set-key "s-2" (lambda () (setf quick t)))
  (press "s-1")
  (let ((start (get-internal-real-time)))
    (press "s-2")
    (loop :repeat 100 :until quick :do (sleep 0.05))
    (under "a chord behind one that hangs is still pressed" (ms start) 1000))
  (global-unset-key "s-1")
  (global-unset-key "s-2")
  (setf harbor/mode:*run* #'funcall))

(let ((start (get-internal-real-time)))
  (sh "sleep 60")
  (under "a program that never answers is given up on"
         (ms start) (* 1000 (+ 2 harbor/sh:*wait-seconds*))))

(harbor/graph:stop-work)
(sb-ext:exit :code (if *broken* 1 0))
