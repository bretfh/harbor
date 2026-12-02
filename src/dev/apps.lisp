(in-package #:harbor/dev)

(defun %data-dirs ()
  (remove-duplicates
   (remove ""
           (append (list (format nil "~a/.local/share" (uiop:getenv "HOME")))
                   (uiop:split-string (or (uiop:getenv "XDG_DATA_DIRS")
                                          "/run/current-system/profile/share")
                                      :separator '(#\:)))
           :test #'string=)
   :test #'string= :from-end t))

(defun %desktop-entry (path)
  (let ((entry (list :id (pathname-name path) :file (namestring path)))
        (in-entry nil))
    (dolist (line (sh:lines (%file path)) entry)
      (cond ((and (plusp (length line)) (char= #\[ (char line 0)))
             (setf in-entry (string= line "[Desktop Entry]")))
            (in-entry
             (let ((at (position #\= line)))
               (when at
                 (let ((key (subseq line 0 at)) (value (subseq line (1+ at))))
                   (flet ((keep (k) (unless (getf entry k) (setf (getf entry k) value))))
                     (cond ((string= key "Name") (keep :name))
                           ((string= key "Icon") (keep :icon))
                           ((string= key "Exec") (keep :exec))
                           ((string= key "StartupWMClass") (keep :wm-class))
                           ((string= key "NoDisplay") (keep :hidden))))))))))))

(defun %entries ()
  (let ((seen (make-hash-table :test 'equal)) (out nil))
    (dolist (dir (%data-dirs) (nreverse out))
      (dolist (path (ignore-errors (directory (format nil "~a/applications/*.desktop" dir))))
        (let ((id (pathname-name path)))
          (unless (gethash id seen)
            (setf (gethash id seen) t)
            (push (%desktop-entry path) out)))))))

(defdevice apps :describes "what is installed to run, by its desktop entry" :every 60)

(defdriver apps ()
  (entries :reads (%entries) :else nil))

(defun %same (a b) (and a b (string-equal a b)))

(defun app-entry (app-id)
  (let ((all (apps-entries)))
    (or (find app-id all :key (lambda (e) (getf e :id)) :test #'%same)
        (find app-id all :key (lambda (e) (getf e :wm-class)) :test #'%same)
        (find-if (lambda (e)
                   (let ((id (getf e :id)))
                     (and id app-id (%same (car (last (uiop:split-string id :separator '(#\.))))
                                           app-id))))
                 all))))

(defvar *named-apps* (make-hash-table :test 'equal :synchronized t))

(defun name-app (app-id name &key icon)
  (setf (gethash app-id *named-apps*) (list :name name :icon icon))
  app-id)

(defun learn-app (app-id title)
  (when (and app-id title (plusp (length app-id)) (plusp (length title))
             (not (gethash app-id *named-apps*)) (not (app-entry app-id)))
    (let ((it (find title (apps-entries) :key (lambda (e) (getf e :name)) :test #'%same)))
      (if it
          (name-app app-id (getf it :name) :icon (getf it :icon))
          (name-app app-id title))))
  app-id)

(defun app-name (app-id)
  (or (getf (gethash app-id *named-apps*) :name)
      (getf (app-entry app-id) :name)
      (and app-id (plusp (length app-id))
           (string-capitalize (car (last (uiop:split-string app-id :separator '(#\.))))))))

(defparameter +icon-themes+ '("Adwaita" "hicolor"))
(defparameter +icon-places+
  '("scalable/apps" "symbolic/apps" "256x256/apps" "128x128/apps" "96x96/apps"
    "64x64/apps" "48x48/apps" "scalable" "symbolic"))

(defun icon-file (name &key (kinds +icon-places+))
  (cond ((null name) nil)
        ((and (plusp (length name)) (char= #\/ (char name 0)) (probe-file name)) name)
        (t (or (loop :for dir :in (%data-dirs)
                     :thereis (loop :for theme :in +icon-themes+
                                    :thereis (loop :for kind :in kinds
                                                   :thereis (loop :for ext :in '("svg" "png")
                                                                  :for file := (format nil "~a/icons/~a/~a/~a.~a"
                                                                                       dir theme kind name ext)
                                                                  :when (probe-file file) :return file))))
               (loop :for dir :in (%data-dirs)
                     :thereis (loop :for ext :in '("svg" "png")
                                    :for file := (format nil "~a/pixmaps/~a.~a" dir name ext)
                                    :when (probe-file file) :return file))))))

(defparameter +fallback-icon+ '("application-x-executable" "scalable/mimetypes" "48x48/mimetypes"))

(defun app-icon (app-id)
  (or (icon-file (or (getf (gethash app-id *named-apps*) :icon)
                     (getf (app-entry app-id) :icon) app-id))
      (icon-file (first +fallback-icon+) :kinds (rest +fallback-icon+))))

(defun %command-of (exec)
  (string-trim " " (with-output-to-string (out)
                     (loop :with skip := nil
                           :for c :across exec
                           :do (cond (skip (setf skip nil))
                                     ((char= c #\%) (setf skip t))
                                     (t (write-char c out)))))))

(defun app-launch (app-id)
  (let ((exec (getf (app-entry app-id) :exec)))
    (when exec (sh:run (format nil "setsid -f ~a" (%command-of exec))) t)))

(defun app-entries ()
  (sort (remove-if (lambda (e)
                     (or (null (getf e :exec)) (null (getf e :name))
                         (string-equal "true" (getf e :hidden))))
                   (copy-list (apps-entries)))
        #'string-lessp :key (lambda (e) (getf e :name))))
