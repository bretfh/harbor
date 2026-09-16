(in-package #:sill/desk)

(defun %sound ()
  (column :class "panel" :align :stretch :spacing 10
    (label "Sound" :class "panel-title")
    (row :align :center :spacing 12
         (slider (dev:audio-volume) :class "level" :low 0 :high 100 :expand 1)
         (percent (dev:audio-volume)))
    (rule)
    (label (or (held (dev:audio-sink)) "no sink"))))

(defun %sys ()
  (column :class "panel" :align :stretch :spacing 12
    (label (format nil "~a@~a" (held (dev:sys-user)) (held (dev:sys-host)))
           :class "panel-title")
    (row :align :center :spacing 18
         (ring (dev:sys-cpu) :class "ring-cpu" :thickness 6 :diameter 56
               (label "cpu"))
         (ring (dev:sys-ram) :class "ring-ram" :thickness 6 :diameter 56
               (label "ram"))
         (ring (dev:sys-disk) :class "ring-disk" :thickness 6 :diameter 56
               (label "dsk")))
    (rule)
    (row :spacing 8 (label "load")
         (label (format nil "~{~a~^ ~}" (held (dev:sys-load)))))))

(defun a-window (each i)
  (declare (ignore i))
  (button :class (if (eql (getf each :id) (held (wm:focused))) "window on" "window")
          :on-click (let ((id (getf each :id)))
                      (lambda () (wm:focus (wm:the-manager) id)))
          (label (let ((said (getf each :title)))
                   (if (plusp (length said)) said "(no title)")))))

(defun %windows ()
  (column :class "panel" :align :stretch :spacing 4
    (label "Windows" :class "panel-title")
    (rows (wm:windows) #'a-window)))

(defun bring-up ()
  (dressed)
  (make-surface "bar" #'%bar :as 'bar :starts :up)
  (make-surface "sound" #'%sound :as 'panel)
  (make-surface "sys" #'%sys :as 'panel)
  (make-surface "windows" #'%windows :as 'overlay)
  (mode:global-set-key "s-RET" (lambda () (sh:run-line "foot")))
  (mode:global-set-key "s-q" (lambda () (wm:close-focused (wm:the-manager))))
  (mode:global-set-key "s-j" (lambda () (wm:step-window (wm:the-manager) 1)))
  (mode:global-set-key "s-k" (lambda () (wm:step-window (wm:the-manager) -1)))
  (mode:global-set-key "s-w" (asks-for "windows"))
  (surfaces))

(defun take-down ()
  (dolist (name +surfaces+ t) (forget-surface name)))
