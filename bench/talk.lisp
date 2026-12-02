(require :sb-bsd-sockets)
(require :uiop)

(defun connect (port)
  (let ((s (make-instance 'sb-bsd-sockets:inet-socket :type :stream :protocol :tcp)))
    (sb-bsd-sockets:socket-connect s #(127 0 0 1) port)
    (sb-bsd-sockets:socket-make-stream s :input t :output t :element-type 'character
                                         :external-format :utf-8)))

(defun %send (stream text)
  (format stream "~6,'0x~a" (length text) text)
  (force-output stream))

(defun %read (stream)
  (let ((head (make-string 6)))
    (unless (= 6 (read-sequence head stream)) (return-from %read nil))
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
       (in (or (uiop:getenv "IN") "HARBOR/USER"))
       (stream (connect port)))
  (%send stream (format nil "(:emacs-rex (slynk:interactive-eval ~a) ~a t 1)"
                      (quoted form) (quoted in)))
  (loop :for reply := (%read stream)
        :while reply
        :do (let ((ok (search "(:return (:ok " reply))
                  (no (search "(:return (:abort" reply)))
             (cond (ok (format t "~&~a~%" (%answer (subseq reply (+ ok 14))))
                       (finish-output)
                       (sb-ext:exit :code 0))
                   (no (format t "~&~a~%" reply)
                       (finish-output)
                       (sb-ext:exit :code 1))))))
