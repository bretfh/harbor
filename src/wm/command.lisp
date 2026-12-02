(in-package #:harbor/wm)

(defun layout-now ()
  (let ((w *wm*)) (when w (%later w))))

(defun end-session ()
  (let ((w *wm*)) (when w (%later w (list :exit)))))

(defun window-focus (it)
  (let ((w *wm*)) (when w (%later w (list :focus it)))))

(defun window-close (&optional it)
  (let ((w *wm*))
    (when w
      (if it
          (%later w (list :focus it) (list :close))
          (%later w (list :close))))))

(defun window-next () (let ((w *wm*)) (when w (%later w (list :next)))))

(defun window-previous () (let ((w *wm*)) (when w (%later w (list :previous)))))

(defun window-float (it)
  (let ((w *wm*)) (when w (%later w (list :float it)))))

(defun window-unfloat (it)
  (let ((w *wm*)) (when w (%later w (list :unfloat it)))))

(defun window-fullscreen (it)
  (let ((w *wm*)) (when w (%later w (list :fullscreen it)))))

(defun window-unfullscreen (it)
  (let ((w *wm*)) (when w (%later w (list :unfullscreen it)))))

(defun window-move (&optional it)
  (let ((w *wm*)) (when w (%later w (list :move it)))))

(defun window-resize (&optional it edges)
  (let ((w *wm*)) (when w (%later w (list :resize it edges)))))

(defun window-maximize (it)
  (let ((w *wm*)) (when w (%later w (list :maximize it)))))

(defun window-unmaximize (it)
  (let ((w *wm*)) (when w (%later w (list :unmaximize it)))))

(defun window-hide (it)
  (let ((w *wm*)) (when w (%later w (list :hide it)))))

(defun window-show (it)
  (let ((w *wm*)) (when w (%later w (list :show it)))))

(defun window-minimize (it)
  (let ((w *wm*)) (when w (%later w (list :minimize it)))))

(defun window-restore (it)
  (let ((w *wm*)) (when w (%later w (list :restore it)))))

(defun window-raise (it)
  (let ((w *wm*)) (when w (%later w (list :raise it)))))

