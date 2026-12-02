(in-package #:harbor/read)

(defvar *reading* (g:make-cell nil))

(defclass prompt ()
  ((prompt    :initarg :prompt    :reader read-prompt)
   (items     :initarg :items     :reader items)
   (text-of   :initarg :text-of   :reader text-of)
   (row       :initarg :row       :reader row-of)
   (on-choose :initarg :on-choose :reader on-choose)
   (on-cancel :initarg :on-cancel :reader on-cancel :initform nil)
   (on        :initarg :on        :reader shown-on  :initform "read")
   (line      :reader line-of)
   (index     :initform (g:make-cell 0)  :reader index)
   (found     :reader found)))

(defmethod print-object ((it prompt) stream)
           (print-unreadable-object (it stream :type t)
                                    (format stream "~a~s" (read-prompt it) (g:value (query it)))))

(defun %items (it)
  (let* ((items (items it))
         (p (g:place items)))
    (cond (p (let ((v (g:value p))) (if (listp v) v (list v))))
          ((functionp items) (funcall items))
          ((listp items) items)
          (t (list items)))))

(defun query (it) (text-cell (line-of it)))
(defun point (it) (point-cell (line-of it)))

(defmethod initialize-instance :after ((it prompt) &key)
           (setf (slot-value it 'line)
                 (make-line :on-edit (lambda (text)
                                       (declare (ignore text))
                                       (setf (g:value (index it)) 0))))
           (setf (slot-value it 'found)
                 (g:make-derived
                  (lambda () (matches (g:value (query it)) (%items it) (text-of it))))))

(defun readingp () (and (g:value *reading*) t))

(defun %now () (g:value *reading*))

(defun read-query () (let ((it (%now))) (when it (g:value (query it)))))
(defun read-point () (let ((it (%now))) (when it (g:value (point it)))))

(defun read-on () (let ((it (%now))) (when it (shown-on it))))

(defun read-candidates ()
  (let ((it (%now))) (when it (g:value (found it)))))

(defun read-index ()
  (let* ((it (%now)) (all (and it (g:value (found it)))))
    (when all (max 0 (min (1- (length all)) (g:value (index it)))))))

(defun read-chosen ()
  (let ((all (read-candidates)) (at (read-index)))
    (when (and all at) (nth at all))))

(defun %caret (query at)
  (let ((at (max 0 (min (length query) at))))
    (ui:row :class "read-query"
            (ui:label (subseq query 0 at))
            (ui:stack :class "read-caret")
            (ui:label (subseq query at)))))

(defun %default-row (it item chosenp)
  (ui:row :class (list "read-row" (when chosenp "on"))
          (ui:label (princ-to-string (funcall (text-of it) item)))))

(defparameter +rows+ 12)

(defun %around (all at)
  (let* ((n (length all))
         (start (max 0 (min (max 0 (- n +rows+)) (- at (floor +rows+ 2))))))
    (values start (subseq all start (min n (+ start +rows+))))))

(defun %tree ()
  (let ((it (%now)))
    (if (null it)
        (ui:label "")
      (let* ((all (g:value (found it)))
             (at (max 0 (min (max 0 (1- (length all))) (g:value (index it))))))
        (multiple-value-bind (start rows) (%around all at)
                             (ui:column :class "read" :align :stretch :spacing 6
                                        (ui:row :class "read-line" :align :center
                                                (ui:label (read-prompt it) :class "read-prompt")
                                                (%caret (g:value (query it)) (g:value (point it))))
                                        (ui:column :class "read-list" :align :stretch
                                                   (loop :for item :in rows
                                                         :for i :from start
                                                         :collect (let ((i i) (item item))
                                                                    (ui:button :class "read-choice" :on-click (lambda ()
                                                                                           (setf (g:value (index it)) i)
                                                                                           (read-accept))
                                                                               (if (row-of it)
                                                                                   (funcall (row-of it) item (= i at))
                                                                                 (%default-row it item (= i at)))))))
                                        (ui:label (format nil "~d/~d" (if all (1+ at) 0) (length all))
                                                  :class "read-count")))))))

(defun %surface ()
  (or (ui:surface "read")
      (ui:create-surface "read" #'%tree
                         :top 0 :left 0 :right 0 :keyboard t)))

(defun read-from (prompt items &key (text #'identity) row on-choose on-cancel on)
  (let ((it (make-instance 'prompt :prompt prompt :items items
                           :text-of text :row row :on (or on "read")
                           :on-choose on-choose :on-cancel on-cancel)))
    (setf (g:value *reading*) it)
    (setf (mode:surface-mode (or on "read")) 'reading)
    (setf (mode:current-mode) 'reading)
    (setf (ui:visiblep (if on (ui:surface on) (%surface))) t)
    it))

(defun %close ()
  (let ((it (%now)))
    (when it
      (setf (g:value *reading*) nil)
      (let ((s (ui:surface (shown-on it))))
        (when s (setf (ui:visiblep s) nil)))
      (mode:settle)
      it)))

(defun read-cancel ()
  (let ((it (%close)))
    (when (and it (on-cancel it)) (funcall (on-cancel it)))
    t))

(defun read-accept ()
  (let* ((it (%now))
         (chosen (read-chosen))
         (query (read-query)))
    (when it
      (%close)
      (let ((does (on-choose it)))
        (when does (funcall does (or chosen query)))))
    t))

(defun read-choose (at)
  (let ((it (%now)))
    (when it (setf (g:value (index it)) at) (read-accept))))

(defun read-next ()
  (let* ((it (%now)) (all (and it (g:value (found it)))))
    (when (and it all)
      (setf (g:value (index it)) (mod (1+ (g:value (index it))) (max 1 (length all)))))
    t))

(defun read-previous ()
  (let* ((it (%now)) (all (and it (g:value (found it)))))
    (when (and it all)
      (setf (g:value (index it)) (mod (1- (g:value (index it))) (max 1 (length all)))))
    t))

(defun read-complete ()
  (let ((it (%now)) (chosen (read-chosen)))
    (when (and it chosen)
      (let ((text (princ-to-string (funcall (text-of it) chosen))))
        (setf (g:value (query it)) text
              (g:value (point it)) (length text))))
    t))

(defmacro %editing (does)
  `(let ((it (%now)))
     (when it (,does (line-of it)))
     t))

(defun read-insert (text)
  (let ((it (%now))) (when it (line-insert (line-of it) text)) t))

(defun read-delete-backward () (%editing line-delete-backward))
(defun read-delete-forward () (%editing line-delete-forward))
(defun read-beginning () (%editing line-beginning))
(defun read-end () (%editing line-end))
(defun read-backward () (%editing line-backward))
(defun read-forward () (%editing line-forward))
(defun read-kill-line () (%editing line-kill-line))
(defun read-clear () (%editing line-clear))
(defun read-kill-word () (%editing line-kill-word))
