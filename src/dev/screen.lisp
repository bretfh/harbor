(in-package #:harbor/dev)

(defun %backlight () (first (directory "/sys/class/backlight/*/")))

(defun %brightness ()
  (let ((at (%backlight)))
    (when at
      (let ((now (sh:number-in (sh:sh "cat ~abrightness 2>/dev/null"
                                      (namestring at))))
            (most (sh:number-in (sh:sh "cat ~amax_brightness 2>/dev/null"
                                       (namestring at)))))
        (when (and now most (plusp most)) (round (* 100 now) most))))))

(defdevice screen
  :describes "the backlight, as a percentage"
  :every 5)

(defdriver screen (:needs "brightnessctl")
  (brightness :reads  (%brightness) :else 0
              :writes (lambda (value)
                        (when (%backlight)
                          (sh:argv "brightnessctl" "--class=backlight" "set"
                                   (format nil "~d%" (max 1 (clamped value))))))))

(defdriver screen (:needs "light")
  (brightness :reads  (%brightness) :else 0
              :writes (lambda (value)
                        (sh:argv "light" "-S" (max 1 (clamped value))))))

(defdriver screen ()
  (brightness :reads (%brightness) :else 0))
