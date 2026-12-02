(in-package #:harbor/read)

(defclass line ()
  ((text    :initform (g:make-cell "") :reader text-cell)
   (point   :initform (g:make-cell 0)  :reader point-cell)
   (on-edit :initarg :on-edit :initform nil :reader on-edit)))

(defun make-line (&key (text "") on-edit)
  (let ((it (make-instance 'line :on-edit on-edit)))
    (setf (g:value (text-cell it)) text
          (g:value (point-cell it)) (length text))
    it))

(defun line-text (it) (g:value (text-cell it)))
(defun line-point (it) (g:value (point-cell it)))

(defun line-put (it text at)
  (setf (g:value (text-cell it)) text
        (g:value (point-cell it)) (max 0 (min (length text) at)))
  (when (on-edit it) (funcall (on-edit it) text))
  it)

(defun (setf line-text) (text it)
  (line-put it text (length text))
  text)

(defun line-insert (it text)
  (let* ((have (line-text it))
         (at (max 0 (min (length have) (line-point it)))))
    (line-put it (concatenate 'string (subseq have 0 at) text (subseq have at))
              (+ at (length text)))))

(defun line-delete-backward (it)
  (let ((have (line-text it))
        (at (line-point it)))
    (when (plusp at)
      (line-put it (concatenate 'string (subseq have 0 (1- at)) (subseq have at)) (1- at)))
    it))

(defun line-delete-forward (it)
  (let ((have (line-text it))
        (at (line-point it)))
    (when (< at (length have))
      (line-put it (concatenate 'string (subseq have 0 at) (subseq have (1+ at))) at))
    it))

(defun line-move (it at)
  (setf (g:value (point-cell it)) (max 0 (min (length (line-text it)) at)))
  it)

(defun line-beginning (it) (line-move it 0))
(defun line-end (it) (line-move it (length (line-text it))))
(defun line-backward (it) (line-move it (1- (line-point it))))
(defun line-forward (it) (line-move it (1+ (line-point it))))

(defun line-kill-line (it)
  (line-put it (subseq (line-text it) 0 (line-point it)) (line-point it)))

(defun line-clear (it) (line-put it "" 0))

(defun line-kill-word (it)
  (let* ((have (line-text it))
         (at (line-point it))
         (head (string-right-trim " " (subseq have 0 at)))
         (cut (or (position #\Space head :from-end t) -1)))
    (line-put it (concatenate 'string (subseq head 0 (1+ cut)) (subseq have at))
              (1+ cut))))
