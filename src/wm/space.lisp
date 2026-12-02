(in-package #:harbor/wm)

(defparameter +spaces+ 9)

(defun %space-of (it) (or (window-space it) 1))

(defun %arrive (w n)
  (let ((want (gethash n (space-focus w))))
    (if (and want (%live w want) (%shown-p want))
        (%focus w want)
        (let ((top (find-if #'%shown-p (stacking-of w))))
          (if top
              (%focus w top)
              (setf (focused-of w) nil (g:value *current*) nil))))))

(defun %switch-space (w n)
  (let ((n (max 1 (min +spaces+ n)))
        (was (current-space)))
    (unless (eql n was)
      (when (focused-of w) (setf (gethash was (space-focus w)) (focused-of w)))
      (setf (g:value *space*) n)
      (g:note "space ~d" n)
      (%arrive w n)
      (setf (dirty w) t))))

(defun %send-to-space (w it n)
  (let ((n (max 1 (min +spaces+ n))))
    (when (and it (not (eql n (%space-of it))))
      (setf (window-space it) n (dirty w) t)
      (setf (gethash n (space-focus w)) it)
      (when (eq it (focused-of w)) (%arrive w (current-space))))))

(defun %follow-to-space (w it)
  (when (and it (not (%here-p it)))
    (when (focused-of w) (setf (gethash (current-space) (space-focus w)) (focused-of w)))
    (setf (g:value *space*) (%space-of it))
    (g:note "space ~d" (%space-of it))
    (setf (dirty w) t)))

(defun spaces-in-use ()
  (sort (remove-duplicates (cons (current-space) (mapcar #'%space-of (windows)))) #'<))

(defun switch-space (n) (let ((w *wm*)) (when w (%later w (list :space n)))))

(defun space-next () (switch-space (1+ (current-space))))

(defun space-previous () (switch-space (1- (current-space))))

(defun window-to-space (it n) (let ((w *wm*)) (when (and w it) (%later w (list :to-space it n)))))

(defun %free-space (w it)
  (loop :for n :from 1 :to +spaces+
        :unless (or (eql n (%space-of it))
                    (find n (windows-of w)
                          :key (lambda (each) (and (not (eq each it)) (%space-of each)))))
          :return n))

(defun %into-own-space (w it)
  (let ((n (%free-space w it)))
    (when (and n (null (window-home-space it)))
      (setf (window-home-space it) (%space-of it)
            (window-space it) n)
      (when (or (eq it (focused-of w)) (null (focused-of w)))
        (setf (g:value *space*) n)
        (g:note "space ~d, for ~a in fullscreen" n (window-app-id it)))
      (setf (dirty w) t))))

(defun %back-home (w it)
  (let ((home (window-home-space it)))
    (when home
      (setf (window-home-space it) nil)
      (let ((here (%here-p it)))
        (setf (window-space it) home)
        (when here
          (setf (g:value *space*) home)
          (g:note "space ~d" home)))
      (setf (dirty w) t))))
