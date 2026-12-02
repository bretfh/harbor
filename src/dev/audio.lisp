(in-package #:harbor/dev)

(defun %sinks ()
  (loop :for line :in (sh:lines (sh:sh "wpctl status"))
        :with inp := nil
        :do (cond ((search "Sinks:" line) (setf inp t))
                  ((and inp (search "Sources:" line)) (setf inp nil)))
        :when (and inp (search "." line) (not (search "Sinks:" line)))
        :collect (let* ((at (position #\. line))
                        (name (string-trim " " (subseq line (1+ at))))
                        (defaultp (search "*" (subseq line 0 (min 8 (length line))))))
                   (list :name (if (search "[vol:" name)
                                   (string-trim " " (subseq name 0 (search "[vol:" name)))
                                 name)
                         :default (and defaultp t)
                         :id (sh:number-in line)))))

(defun %volume ()
  (let ((n (sh:number-in (sh:sh "wpctl get-volume @DEFAULT_AUDIO_SINK@"))))
    (when n (round (* 100 n)))))

(defun %mutedp ()
  (and (search "MUTED" (sh:sh "wpctl get-volume @DEFAULT_AUDIO_SINK@")) t))

(defun %default-sink ()
  (getf (find-if (lambda (each) (getf each :default)) (%sinks)) :name))

(defdevice audio
           :describes "the default sink: how loud, whether it is muted, and what else
there is to play through"
           :tails '("pactl subscribe"))

(defdriver audio (:needs "wpctl")
           (volume :reads (%volume) :else 0
                   :writes (lambda (value)
                             (sh:argv "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@"
                                      (format nil "~d%" (clamped value)))))
           (muted :reads (%mutedp)
                  :writes (writes-line "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
           (sinks :reads (%sinks) :writes (writes-argv "wpctl" "set-default"))
           (sink :reads (%default-sink) :else "no sink" :writes (writes-argv "wpctl" "set-default")))

(defdriver audio (:needs "pamixer")
           (volume :reads (sh:number-in (sh:sh "pamixer --get-volume")) :else 0
                   :writes (lambda (value)
                             (sh:argv "pamixer" "--set-volume" (clamped value))))
           (muted :reads (and (search "true" (sh:sh "pamixer --get-mute")) t)
                  :writes (writes-line "pamixer --toggle-mute")))
