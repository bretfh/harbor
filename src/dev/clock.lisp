(in-package #:sill/dev)

(defun %part (name)
  (multiple-value-bind (second minute hour day month year weekday)
      (decode-universal-time (get-universal-time))
    (ecase name
      (:second second)
      (:minute (format nil "~2,'0d" minute))
      (:hour (format nil "~2,'0d" hour))
      (:day day)
      (:month month)
      (:year year)
      (:weekday weekday))))

(defdevice clock :describes "the time, a reading each" :refreshes 1)

(defdriver clock ()
  (second  :reads (%part :second))
  (minute  :reads (%part :minute))
  (hour    :reads (%part :hour))
  (day     :reads (%part :day))
  (month   :reads (%part :month))
  (year    :reads (%part :year))
  (weekday :reads (%part :weekday)))
