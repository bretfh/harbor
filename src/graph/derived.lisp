(in-package #:sill/graph)

(defstruct (memo (:constructor memo (value from at)) (:copier nil) (:predicate memop))
  value from at)

(defun current-mtime (x)
  (let ((h (and (typep x 'derived) (cached x))))
    (if (memop h) (memo-at h) (mtime x))))

(defun currentp (x at)
  (and (eql at (current-mtime x)) (validp x)))

(defun %settled (each at)
  (or (currentp each at)
      (and (typep each 'derived)
           (not (live-p each))
           (let ((*reading* nil))
             (held each)
             (eql at (current-mtime each))))))

(defun %whole (from)
  (loop :for (each . at) :in from :always (%settled each at)))

(defun validp (x)
  (cond ((not (typep x 'derived)) t)
        ((live-p x) t)
        ((not (memop (cached x))) nil)
        ((eql (verified-at x) *revision*) t)
        (t (let ((h (cached x))
                 (w *revision*))
             (when (%whole (memo-from h))
               (when (eql w *revision*) (setf (verified-at x) w))
               t)))))

(defun %holds (n)
  (let ((h (cached n)))
    (when (and (memop h) (%whole (memo-from h))) h)))

(defun stale-p (n) (not (%holds n)))

(defun pending-p (n)
  (and (typep n 'derived) (not (live-p n)) (not (%holds n))))

(defun %waiter (n)
  (or (waiting n)
      (progn (cas-p (slot-value n 'waiting) nil
                    (cons (bordeaux-threads:make-lock "sill/working")
                          (bordeaux-threads:make-condition-variable)))
             (waiting n))))

(defun %wait (n)
  (let ((it (%waiter n)))
    (bordeaux-threads:with-lock-held ((car it))
      (if (computing-thread n)
          (bordeaux-threads:condition-wait (cdr it) (car it) :timeout *retry-seconds*)
          (bordeaux-threads:condition-notify (cdr it))))))

(defun %done (n)
  (let ((it (%waiter n)))
    (bordeaux-threads:with-lock-held ((car it))
      (setf (computing-thread n) nil (claimed-at n) nil)
      (bordeaux-threads:condition-notify (cdr it)))))

(defun %overdue (n)
  (let ((since (claimed-at n)))
    (and (computing-thread n) since
         (> (- (get-universal-time) since) *give-up-seconds*))))

(defun %timed (n began)
  (setf (waits-p n)
        (> (- (get-internal-real-time) began)
           (* *brief-seconds* internal-time-units-per-second)))
  n)

(defun %edges (n from)
  (let ((had (depends-on n))
        (now (remove-duplicates (mapcar #'car from))))
    (dolist (on had) (unless (member on now) (undepend n on)))
    (setf (depends-on n) now)
    (dolist (on now) (depend n on))))

(defun %broke (n condition)
  (when *broke* (funcall *broke* condition n))
  nil)

(defun %mine (n)
  (let ((reading (cons :reading nil))
        (from nil)
        (began (get-internal-real-time)))
    (unwind-protect
         (block mine
           (handler-bind ((error (lambda (c)
                                   (%broke n c)
                                   (return-from mine (values nil :broke nil)))))
             (let ((v (let ((*reading* reading)) (works n))))
               (%timed n began)
               (setf from (cdr reading))
               (cond ((%whole from)
                      (let* ((had (last-good n))
                             (unmoved (and (memop had) (same v (memo-value had))))
                             (at (if unmoved (memo-at had) (1+ (current-mtime n)))))
                        (setf (cached n) (memo v from at)
                              (last-good n) (cached n)
                              (verified-at n) -1)
                        (values v t at)))
                     (t (values v nil nil))))))
      (%edges n (or from (cdr reading))))))

(defun %had (n)
  (let ((h (last-good n)))
    (when (memop h) (memo-value h))))

(defun %gave-up (n)
  (%broke n (make-condition 'simple-error
                            :format-control "~s could not be worked out within ~d second~:p"
                            :format-arguments (list n *give-up-seconds*)))
  (values (%had n) (current-mtime n)))

(defun %work-out (n)
  (let ((me (bordeaux-threads:current-thread))
        (due (+ (get-universal-time) *give-up-seconds*)))
    (loop
      (let ((h (%holds n)))
        (when h (return (values (memo-value h) (memo-at h)))))
      (when (eq (computing-thread n) me)
        (error "~s is worked out from itself." n))
      (when (> (get-universal-time) due) (return (%gave-up n)))
      (when (%overdue n) (return (values (%had n) (current-mtime n))))
      (if (and (null (computing-thread n))
               (cas-p (slot-value n 'computing-thread) nil me))
          (multiple-value-bind (v stands at)
              (unwind-protect (progn (setf (claimed-at n) (get-universal-time))
                                     (%mine n))
                (%done n))
            (cond ((eq stands :broke) (return (values (%had n) (current-mtime n))))
                  (stands (return (values v at)))))
          (%wait n)))))

(defun %landed (n)
  (sb-ext:atomic-update *revision* #'1+)
  (let ((epoch (sb-ext:atomic-update *visit* #'1+)))
    (let ((*visiting* epoch))
      (dolist (each (dependents n)) (touch each))))
  n)

(defun %hand-off (n)
  (when (cas-p (slot-value n 'scheduled) nil t)
    (later (lambda ()
             (unwind-protect (progn (%work-out n) (%landed n))
               (setf (scheduled n) nil)))))
  (let ((h (%holds n)))
    (if h
        (values (memo-value h) (memo-at h))
        (values (%had n) (current-mtime n)))))

(defmethod held ((n derived))
  (if (live-p n)
      (let ((before (mtime n)))
        (%noted n before (works n)))
      (let ((h (%holds n)))
        (cond (h (%noted n (memo-at h) (memo-value h)))
              ((and (waits-p n) (not *await-inline*))
               (multiple-value-bind (v at) (%hand-off n) (%noted n at v)))
              (t (multiple-value-bind (v at) (%work-out n) (%noted n at v)))))))

(defun depend-on (x)
  (if (and (typep x 'derived) (not (live-p x)))
      (progn (held x) x)
      (%noted x (current-mtime x) x)))

;; A memo stands until what it read moves. When it is the code that moved and
;; not the data -- a function redefined under a running image -- nothing read
;; anything different, so this is how you say so.
(defun forget (n)
  (when (typep n 'derived)
    (setf (cached n) +unread+)
    (setf (last-good n) +unread+))
  (touch n)
  n)
