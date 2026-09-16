(in-package #:sill/graph)

(defvar *workers* 4)
(defvar *pool* nil)
(defvar *ticks* nil)
(defvar *clock* nil)

(defstruct (pool (:copier nil))
  threads
  (queue nil)
  (lock (bordeaux-threads:make-lock "sill/work"))
  (gate (bordeaux-threads:make-condition-variable))
  (stopping nil))

(defstruct (tick (:constructor %tick (every does)) (:copier nil))
  every does (due 0) (gone nil))

(defun %take (p)
  (bordeaux-threads:with-lock-held ((pool-lock p))
    (loop :until (or (pool-queue p) (pool-stopping p))
          :do (bordeaux-threads:condition-wait (pool-gate p) (pool-lock p) :timeout 1))
    (pop (pool-queue p))))

(defun %works (p)
  (loop :until (pool-stopping p)
        :for thunk := (%take p)
        :when thunk
          :do (handler-case (funcall thunk)
                (error (c) (when *broke* (funcall *broke* c nil))))))

(defun %pool ()
  (or *pool*
      (let ((p (make-pool)))
        (setf (pool-threads p)
              (loop :repeat *workers*
                    :collect (bordeaux-threads:make-thread
                              (lambda () (%works p)) :name "sill/work")))
        (setf *pool* p))))

(defun later (thunk)
  (let ((p (%pool)))
    (bordeaux-threads:with-lock-held ((pool-lock p))
      (setf (pool-queue p) (append (pool-queue p) (list thunk)))
      (bordeaux-threads:condition-notify (pool-gate p)))
    thunk))

(defun %now () (/ (get-internal-real-time) internal-time-units-per-second))

(defun %ticking ()
  (loop
    (let ((due nil) (wait 1))
      (setf wait 1)
      (dolist (each *ticks*)
        (cond ((tick-gone each))
              ((<= (tick-due each) (%now))
               (setf (tick-due each) (+ (%now) (tick-every each)))
               (push each due))
              (t (setf wait (min wait (max 0.01 (- (tick-due each) (%now))))))))
      (dolist (each due) (later (tick-does each)))
      (setf *ticks* (remove-if #'tick-gone *ticks*))
      (unless *ticks* (setf *clock* nil) (return))
      (sleep wait))))

(defun repeat (seconds does)
  (let ((it (%tick seconds does)))
    (setf (tick-due it) (+ (%now) seconds))
    (sb-ext:atomic-update *ticks* (lambda (had) (cons it had)))
    (unless *clock*
      (setf *clock* (bordeaux-threads:make-thread #'%ticking :name "sill/clock")))
    it))

(defun cancel (it) (setf (tick-gone it) t) it)

(defun stop-work ()
  (let ((p *pool*))
    (dolist (each *ticks*) (cancel each))
    (when p
      (bordeaux-threads:with-lock-held ((pool-lock p))
        (setf (pool-stopping p) t)
        (bordeaux-threads:condition-notify (pool-gate p)))
      (dolist (each (pool-threads p))
        (ignore-errors (bordeaux-threads:join-thread each :timeout 2))))
    (setf *pool* nil)
    nil))
