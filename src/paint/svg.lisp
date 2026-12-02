(in-package #:harbor/paint)

(cffi:define-foreign-library librsvg
  (:unix (:or "librsvg-2.so.2" "librsvg-2.so")))

(defvar *rsvg* nil)

(defun %rsvg ()
  (or *rsvg*
      (setf *rsvg* (and (ignore-errors (cffi:use-foreign-library librsvg)) t))))

(cffi:defcstruct rsvg-rectangle
  (x :double) (y :double) (width :double) (height :double))

(defvar *drawings* (make-hash-table :test 'equal :synchronized t))

(defun %ink-sheet (color)
  (when color
    (destructuring-bind (r g b &rest ignore) color
      (declare (ignore ignore))
      (format nil "* { fill: #~2,'0x~2,'0x~2,'0x !important; }" r g b))))

(defun %drawing (path color)
  (let* ((name (namestring path))
         (stamp (ignore-errors (file-write-date name)))
         (key (list name color))
         (had (gethash key *drawings*)))
    (if (and had (eql stamp (car had)))
        (cdr had)
        (let ((handle (cffi:with-foreign-object (err :pointer)
                        (setf (cffi:mem-ref err :pointer) (cffi:null-pointer))
                        (cffi:foreign-funcall "rsvg_handle_new_from_file"
                                              :string name :pointer err :pointer))))
          (when had
            (cffi:foreign-funcall "g_object_unref" :pointer (cdr had) :void))
          (cond ((cffi:null-pointer-p handle) (remhash key *drawings*) nil)
                (t (let ((sheet (%ink-sheet color)))
                     (when sheet
                       (cffi:with-foreign-string ((css length) sheet :null-terminated-p nil)
                         (cffi:foreign-funcall "rsvg_handle_set_stylesheet"
                                               :pointer handle :pointer css
                                               :size length :pointer (cffi:null-pointer)
                                               :int))))
                   (setf (gethash key *drawings*) (cons stamp handle))
                   handle))))))

(defun draw-svg (m path x y width height &optional color)
  (when (%rsvg)
    (let ((handle (%drawing path color)))
      (when handle
        (cffi:with-foreign-object (viewport '(:struct rsvg-rectangle))
          (setf (cffi:foreign-slot-value viewport '(:struct rsvg-rectangle) 'x) (float x 1d0)
                (cffi:foreign-slot-value viewport '(:struct rsvg-rectangle) 'y) (float y 1d0)
                (cffi:foreign-slot-value viewport '(:struct rsvg-rectangle) 'width) (float width 1d0)
                (cffi:foreign-slot-value viewport '(:struct rsvg-rectangle) 'height) (float height 1d0))
          (plusp (cffi:foreign-funcall "rsvg_handle_render_document"
                                       :pointer handle
                                       :pointer (cl-cairo2::get-pointer (context m))
                                       :pointer viewport
                                       :pointer (cffi:null-pointer)
                                       :int)))))))
