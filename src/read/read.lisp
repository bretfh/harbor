(in-package #:sill/read)

;;; Reading something with completion: a surface that holds the keyboard, a
;;; query you type into, and a list that filters as you type. Everything it
;;; shows is worked out from places, so a list that is a place -- the windows,
;;; say -- reshuffles under the prompt while it is up, with no keystroke.

(defvar *reading* (g:make-cell nil))

(defclass prompt ()
  ((prompt    :initarg :prompt    :reader read-prompt)
   (items     :initarg :items     :reader items)
   (text-of   :initarg :text-of   :reader text-of)
   (row       :initarg :row       :reader row-of)
   (on-choose :initarg :on-choose :reader on-choose)
   (on-cancel :initarg :on-cancel :reader on-cancel :initform nil)
   (was-mode  :initarg :was-mode  :reader was-mode  :initform nil)
   (query     :initform (g:make-cell "") :reader query)
   (point     :initform (g:make-cell 0)  :reader point)
   (index     :initform (g:make-cell 0)  :reader index)
   (found     :reader found)))

(defmethod print-object ((it prompt) stream)
  (print-unreadable-object (it stream :type t)
    (format stream "~a~s" (read-prompt it) (g:value (query it)))))

;; the list a config handed over: a list as it stands, or a place or a name to
;; read, so what it answers now is what the prompt shows now.
(defun %items (it)
  (let* ((said (items it))
         (p (g:place said)))
    (cond (p (let ((v (g:value p))) (if (listp v) v (list v))))
          ((functionp said) (funcall said))
          ((listp said) said)
          (t (list said)))))

(defmethod initialize-instance :after ((it prompt) &key)
  (setf (slot-value it 'found)
        (g:make-derived
         (lambda () (matches (g:value (query it)) (%items it) (text-of it))))))

(defun readingp () (and (g:value *reading*) t))

(defun %now () (g:value *reading*))

(defun read-query () (let ((it (%now))) (when it (g:value (query it)))))
(defun read-point () (let ((it (%now))) (when it (g:value (point it)))))

(defun read-candidates ()
  (let ((it (%now))) (when it (g:value (found it)))))

(defun read-index ()
  (let* ((it (%now)) (all (and it (g:value (found it)))))
    (when all (max 0 (min (1- (length all)) (g:value (index it)))))))

(defun read-chosen ()
  (let ((all (read-candidates)) (at (read-index)))
    (when (and all at) (nth at all))))

;;; What the surface shows. A config restyles it like anything else, and can
;;; replace it outright by declaring a surface called "read" of its own.

(defun %caret (said at)
  (let ((at (max 0 (min (length said) at))))
    (ui:row :class "read-query"
      (ui:label (subseq said 0 at))
      (ui:label "▏" :class "read-caret")
      (ui:label (subseq said at)))))

(defun %default-row (it item chosenp)
  (ui:row :class (list "read-row" (when chosenp "on"))
    (ui:label (princ-to-string (funcall (text-of it) item)))))

(defun %tree ()
  (let ((it (%now)))
    (if (null it)
        (ui:label "")
        (let* ((all (g:value (found it)))
               (at (max 0 (min (max 0 (1- (length all))) (g:value (index it))))))
          (ui:column :class "read" :align :stretch :spacing 6
            (ui:row :class "read-line" :align :center
              (ui:label (read-prompt it) :class "read-prompt")
              (%caret (g:value (query it)) (g:value (point it))))
            (ui:scroll :class "read-list" :fixed-height 320
                       :offset (* 0 at)
              (ui:column :align :stretch
                (loop :for item :in all
                      :for i :from 0
                      :collect (let ((i i) (item item))
                                 (ui:button :on-click (lambda ()
                                                        (setf (g:value (index it)) i)
                                                        (read-accept))
                                   (if (row-of it)
                                       (funcall (row-of it) item (= i at))
                                       (%default-row it item (= i at))))))))
            (ui:label (format nil "~d/~d" (if all (1+ at) 0) (length all))
                      :class "read-count"))))))

(defun %surface ()
  (or (ui:surface "read")
      (ui:create-surface "read" #'%tree
                         :top 0 :left 0 :right 0 :keyboard t)))

;;; Opening and closing

(defun read-from (prompt items &key (text #'identity) row on-choose on-cancel)
  (let ((it (make-instance 'prompt :prompt prompt :items items
                                    :text-of text :row row
                                    :on-choose on-choose :on-cancel on-cancel
                                    :was-mode (mode:current-mode))))
    (setf (g:value *reading*) it)
    (setf (mode:current-mode) 'reading)
    (setf (ui:visiblep (%surface)) t)
    it))

(defun %close ()
  (let ((it (%now)))
    (when it
      (setf (g:value *reading*) nil)
      (setf (mode:current-mode) (was-mode it))
      (let ((s (ui:surface "read")))
        (when s (setf (ui:visiblep s) nil)))
      it)))

(defun read-cancel ()
  (let ((it (%close)))
    (when (and it (on-cancel it)) (funcall (on-cancel it)))
    t))

(defun read-accept ()
  (let* ((it (%now))
         (chosen (read-chosen))
         (said (read-query)))
    (when it
      (%close)
      (let ((does (on-choose it)))
        (when does (funcall does (or chosen said)))))
    t))

;;; Moving about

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
      (let ((said (princ-to-string (funcall (text-of it) chosen))))
        (setf (g:value (query it)) said
              (g:value (point it)) (length said))))
    t))

;;; Editing the query

(defun %put (said at)
  (let ((it (%now)))
    (when it
      (setf (g:value (query it)) said
            (g:value (point it)) (max 0 (min (length said) at))
            (g:value (index it)) 0))
    t))

(defun read-insert (text)
  (let* ((it (%now)) (said (and it (g:value (query it)))))
    (when it
      (let ((at (max 0 (min (length said) (g:value (point it))))))
        (%put (concatenate 'string (subseq said 0 at) text (subseq said at))
              (+ at (length text)))))
    t))

(defun read-delete-backward ()
  (let* ((it (%now)) (said (and it (g:value (query it)))))
    (when (and it (plusp (g:value (point it))))
      (let ((at (g:value (point it))))
        (%put (concatenate 'string (subseq said 0 (1- at)) (subseq said at)) (1- at))))
    t))

(defun read-delete-forward ()
  (let* ((it (%now)) (said (and it (g:value (query it)))))
    (when (and it (< (g:value (point it)) (length said)))
      (let ((at (g:value (point it))))
        (%put (concatenate 'string (subseq said 0 at) (subseq said (1+ at))) at)))
    t))

(defun read-beginning ()
  (let ((it (%now))) (when it (setf (g:value (point it)) 0)) t))

(defun read-end ()
  (let ((it (%now)))
    (when it (setf (g:value (point it)) (length (g:value (query it))))) t))

(defun read-backward ()
  (let ((it (%now)))
    (when it (setf (g:value (point it)) (max 0 (1- (g:value (point it)))))) t))

(defun read-forward ()
  (let ((it (%now)))
    (when it (setf (g:value (point it))
                   (min (length (g:value (query it))) (1+ (g:value (point it)))))))
  t)

(defun read-kill-line ()
  (let* ((it (%now)) (said (and it (g:value (query it)))))
    (when it (%put (subseq said 0 (g:value (point it))) (g:value (point it))))
    t))

(defun read-clear () (%put "" 0))

(defun read-kill-word ()
  (let* ((it (%now)) (said (and it (g:value (query it)))))
    (when it
      (let* ((at (g:value (point it)))
             (head (string-right-trim " " (subseq said 0 at)))
             (cut (or (position #\Space head :from-end t) -1)))
        (%put (concatenate 'string (subseq head 0 (1+ cut)) (subseq said at))
              (1+ cut))))
    t))
