#+xcvb (module (:depends-on ("parse" "help" "argv" (:asdf "hu.dwim.stefil"))))

(defpackage :command-line-arguments/test
  (:use :cl :command-line-arguments :alexandria :hu.dwim.stefil))

(in-package :command-line-arguments/test)

;;; Testing command-line-arguments.

(defsuite* (test-suite
            :in root-suite
            :documentation "Testing command-line-arguments"))

(defparameter *opt-spec*
 '((("all" #\a) :type boolean :documentation "do it all")
   ("blah" :type string :initial-value "blob" :documentation "This is a very long multi line documentation. The function SHOW-OPTION-HELP should display this properly indented, that is all lines should start at the same column.")
   (("verbose" #\v) :type boolean :documentation "include debugging output")
   (("file" #\f) :type string :documentation "read from file instead of standard input")
   (("xml-port" #\x) :type integer :optional t :documentation "specify port for an XML listener")
   (("http-port" #\h) :type integer :initial-value 80 :documentation "specify port for an HTTP listener")
   ("enable-cache" :type boolean :documentation "enable cache for queries")
   ("path" :type string :list t :optional t :documentation "add given directory to the path")
   ("port" :type integer :list (:initial-contents (1 2)) :optional t :documentation "add a normal listen on given port")))

(deftest test-process-command-line-options ()
  (multiple-value-bind (options arguments)
    (process-command-line-options
     *opt-spec*
     '("--all" "--no-verbose" "--file" "foo" "-f" "-v" "-v"
       "-x" "--disable-cache" "-h" "8080"
       "--no-port" "--port" "3" "--port=4"
       "--path" "/foo" "--path" "/bar"
       "--" "--foo" "bar" "baz"))
    (is (equal arguments '("--foo" "bar" "baz")))
    (is (equal (stable-sort (alexandria:plist-alist options) 'string< :key 'car)
               '((:all . t) (:blah . "blob") (:enable-cache) (:file . "-v") (:file . "foo")
                 (:http-port . 8080) (:http-port . 80) (:path "/foo" "/bar") (:port 3 4)
                 (:verbose . t) (:verbose) (:xml-port . t)))))
  nil)

(deftest test-show-option-help ()
  (let ((spec '((("mode" #\m) :type string :initial-value "all"
                  :documentation "select a mode"))))
    (is (string= (with-output-to-string (s) (show-option-help spec :stream s))
                 "  --mode -m                       string   select a mode (default: \"all\")
"))
    (is (search "-m --mode" (with-output-to-string (s)
                              (show-option-help spec :sort-names t :stream s))))))

(defun run-tests ()
  (funcall-test-with-feedback-message 'test-suite))

(deftest test-parameters-and-actions ()
  (let ((spec '(("file" :type string) ("count" :type integer)
                ("flag" :type boolean) ("unused" :action nil)
                ("alias" :action :other) ("upper" :type string :action string-upcase))))
    (signals error (process-command-line-options spec '("--file")))
    (signals error (process-command-line-options spec '("--count")))
    (is (equal (process-command-line-options spec '("--file" "--count"))
               '(:file "--count")))
    (is (equal (process-command-line-options spec '("--flag=no" "--unused" "--alias" "--upper=foo"))
               '(:upper "FOO" :other t :flag nil)))
    (let ((flag (make-array 6 :element-type 'character :adjustable t
                            :initial-contents "--flag")))
      (is (equal (process-command-line-options spec (list flag)) '(:flag t))))
    (let ((*command-line-arguments* '("--flag" "no")))
      (is (equal (multiple-value-list (process-command-line-options spec))
                 '((:flag t) ("no")))))))

(deftest test-prepared-list-options ()
  (let ((spec (prepare-command-line-options-specification
               '(("path" :type string :list (:initial-contents (".")) :optional t)))))
    (is (null (process-command-line-options spec nil)))
    (is (equal (process-command-line-options spec '("--path=A" "--path=B"))
               '(:path ("." "A" "B"))))
    (is (equal (process-command-line-options spec '("--no-path")) '(:path nil)))
    (is (null (process-command-line-options spec nil)))))

(defvar *command-result*)
(define-command record-options (pos &rest tail &spec
                                '(("text" :type string :action string-upcase)
                                  (#\d :type string :initial-value (one two))
                                  ("flag" :action :alias)))
  "Give ~A literally." "Finish with ~%."
  (setf *command-result* (list pos tail text d flag)))

(define-command record-declared (&spec '(("text" :type string :action #'string-upcase)))
  "" ""
  (declare (optimize (debug 2)))
  (declare (ignorable text))
  text)

(define-command record-rest (pos &rest tail) "" ""
  (setf *command-result* (list pos tail)))

(deftest test-defined-command ()
  (let ((*command-result* nil))
    (is (equal (record-options "p" :tail '("a" "b") :text "hello" :alias t)
               '("p" ("a" "b") "HELLO" (one two) t)))
    (is (equal (record-declared :text "mixed") "MIXED"))
    (let ((*command-line-arguments* '("--text=lower" "--flag" "p" "a" "b"))
          (*package* (find-package :cl-user))
          (uiop:*lisp-interaction* t))
      (run-record-options)
      (is (eq *package* (find-package :cl-user)))
      (is uiop:*lisp-interaction*)
      (is (equal *command-result* '("p" ("a" "b") "LOWER" (one two) t))))
    (let ((*command-line-arguments* '("p" "a" "b")))
      (run-record-rest)
      (is (equal *command-result* '("p" ("a" "b")))))
    (let ((help (with-output-to-string (*standard-output*) (show-help-for-record-options))))
      (is (search "Give ~A literally." help))
      (is (search "Finish with ~%." help)))))

(deftest test-command-line-arity ()
  (is (search "demo: Too few arguments. Expected at least 2, got 1"
              (handler-case
                  (handle-command-line nil #'list :command-line '("x") :name "demo"
                                       :positional-arity 2 :rest-arity t)
                (command-line-arity (condition) (princ-to-string condition))))))
