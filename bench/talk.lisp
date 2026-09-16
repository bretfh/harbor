;;; Talk to a running sill the way an editor does: one slynk rex, one answer.
;;;
;;;   make talk FORM='(sill/live:stir)'
;;;
;;; The wire is six hex digits of length and then the form, both ways. Nothing
;;; here reads what comes back: a reply names symbols in packages this image
;;; does not have, and it is the text of the answer we are after anyway.

(require :sb-bsd-sockets)
(require :uiop)

(defun connect (port)
  (let ((s (make-instance 'sb-bsd-sockets:inet-socket :type :stream :protocol :tcp)))
    (sb-bsd-sockets:socket-connect s #(127 0 0 1) port)
    (sb-bsd-sockets:socket-make-stream s :input t :output t :element-type 'character
                                         :external-format :utf-8)))

(defun say (stream text)
  (format stream "~6,'0x~a" (length text) text)
  (force-output stream))

(defun hear (stream)
  (let ((head (make-string 6)))
    (unless (= 6 (read-sequence head stream)) (return-from hear nil))
    (let* ((n (parse-integer head :radix 16))
           (body (make-string n)))
      (read-sequence body stream)
      body)))

(defun quoted (text)
  (with-output-to-string (out)
    (write-char #\" out)
    (loop :for c :across text
          :do (when (or (char= c #\") (char= c #\\)) (write-char #\\ out))
              (write-char c out))
    (write-char #\" out)))

;; what slynk answered with, out of the reply it came wrapped in: a printed
;; string if it printed one, else everything up to the id at the end.
(defun %answer (rest)
  (if (and (plusp (length rest)) (char= #\" (char rest 0)))
      (with-output-to-string (out)
        (loop :with skip := nil
              :for i :from 1 :below (length rest)
              :for c := (char rest i)
              :do (cond (skip (write-char c out) (setf skip nil))
                        ((char= c #\\) (setf skip t))
                        ((char= c #\") (return))
                        (t (write-char c out)))))
      (string-trim " )" rest)))

(let* ((port (parse-integer (or (uiop:getenv "PORT") "4005")))
       (form (or (uiop:getenv "FORM") "(+ 1 2)"))
       (in (or (uiop:getenv "IN") "SILL/USER"))
       (stream (connect port)))
  (say stream (format nil "(:emacs-rex (slynk:interactive-eval ~a) ~a t 1)"
                      (quoted form) (quoted in)))
  (loop :for said := (hear stream)
        :while said
        :do (let ((ok (search "(:return (:ok " said))
                  (no (search "(:return (:abort" said)))
             (cond (ok (format t "~&~a~%" (%answer (subseq said (+ ok 14))))
                       (finish-output)
                       (sb-ext:exit :code 0))
                   (no (format t "~&~a~%" said)
                       (finish-output)
                       (sb-ext:exit :code 1))))))
