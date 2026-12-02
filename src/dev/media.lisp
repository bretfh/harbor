(in-package #:harbor/dev)

(defun %player (player what)
  (sh:sh "playerctl~@[ -p ~a~] ~a 2>/dev/null" player what))

(defun %meta (player key)
  (non-empty (%player player (format nil "metadata ~a" key))))

(defun %tells (player verb)
  (lambda (value)
    (declare (ignore value))
    (apply #'sh:argv "playerctl"
           (append (when player (list "-p" player)) (list verb)))
    t))

(defdevice media :describes "what is playing, through mpris")

(defdriver media
    (:needs "playerctl" :takes (player)
     :tails (list (format nil "playerctl~@[ -p ~a~] --follow status" player)))
  (status   :reads (let ((text (%player player "status")))
                     (cond ((search "Playing" text) :playing)
                           ((search "Paused" text) :paused)
                           ((plusp (length text)) :stopped))))
  (title    :reads (%meta player "xesam:title"))
  (artist   :reads (%meta player "xesam:artist"))
  (album    :reads (%meta player "xesam:album"))
  (art      :reads (%meta player "mpris:artUrl"))
  (position :reads (sh:number-in (%player player "position")) :else 0)
  (length   :else 0
             :reads (let ((text (%meta player "mpris:length")))
                      (when text
                        (let ((n (sh:number-in text))) (when n (round n 1000000))))))
  (play     :reads "play"     :writes (%tells player "play"))
  (pause    :reads "pause"    :writes (%tells player "pause"))
  (next     :reads "next"     :writes (%tells player "next"))
  (previous :reads "previous" :writes (%tells player "previous"))
  (stop     :reads "stop"     :writes (%tells player "stop")))
