(in-package #:harbor/user)

(defsetting wallpaper "asheville")

(defun wallpapers ()
  (mapcar #'pathname-name
          (directory (merge-pathnames (make-pathname :name :wild :type "png")
                                      (harbor-file "assets/wallpaper/")))))

(defun shuffle-wallpaper ()
  (let ((others (remove (wallpaper) (wallpapers) :test #'string=)))
    (when others
      (setf (wallpaper) (nth (random (length others)) others)))))

(defun wallpaper-file ()
  (harbor-file (format nil "assets/wallpaper/~a.png" (wallpaper))))

(defstyles desktop ()
  (".desktop" :background-color (color :harbor))
  (".wallpaper" :object-fit "cover"))

(defsurface desktop (:left 0 :top 0 :right 0 :bottom 0 :visible t)
  (stack :class "desktop"
         (image (namestring (wallpaper-file)) :class "wallpaper")
         (button :on-click '(progn (when (popup-open-p) (popup-close)) (close-glance) (when (readingp) (read-cancel))))))
