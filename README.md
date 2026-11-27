command-line-arguments
======================

A library for parsing command-line arguments.

Use it in conjunction with [asdf:program-op](https://common-lisp.net/project/asdf/) or
[cl-launch](http://cliki.net/cl-launch) for portable processing of command-line arguments.


Usage
-----

Here is what a prototypical use looks like:

    (defparameter +command-line-spec+
      '(((#\b) :type boolean :optional t :documentation "what optional -b flag does")
        (("check" #\c) :type string :optional t :documentation "a --check or -c flag that takes a string")
        (("verbose") :type boolean :optional t :documentation "only a verbose --verbose is accepted")
        (("warn" "warning" #\w) :type boolean :optional t :documentation "multiple spellings possible")
        (("help" #\h #\?) :type boolean :optional t :documentation "--help -h -?, good practice to have")
        (("version" #\V) :type boolean :optional t :documentation "--version or -V, you get the idea")))

    ;; for the positional arguments, see below :positional-arity and :rest-arity
    (defun my-program-function (arg1 arg2 rest-args &key b check verbose warn help version)
       (when help (show-option-help +command-line-spec+ :sort-names t) (uiop:quit))
       (when version (show-version) (uiop:quit))
       ...)

    (defun main (args)
      (handle-command-line
        ;; the spec as above, or prepared with prepare-command-line-options-specification
        +command-line-spec+
        ;; the function to call with the arguments as parsed
        'my-program-function
        ;; the arguments to parse
        :command-line args
        ;; the program name to use in case of an error message
        :name "my-program"
        ;; the number of mandatory positional arguments for this command (default: 0)
        :positional-arity 2
        ;; What to do with the rest of the positional arguments.
        ;; T means pass the list of the rest of the command-line-arguments as one lisp argument.
        ;; NIL requires an exact positional count. A keyword passes the rest under that key.
        :rest-arity t))

### Parsing options

`(process-command-line-options spec argv)` returns an option plist and the
remaining positional arguments. Parsing stops at the first positional argument
or at `--`, which is consumed. Repeated scalar options put the latest value
first, so `getf` retrieves it. A prepared specification from
`prepare-command-line-options-specification` can be reused for independent calls.

A character names a short option, a string names a long option, and a list of
names gives aliases. Boolean switches take an explicit value via `--flag=no`,
or can be negated with `--no-flag`. A bare `--flag` leaves the following token
for further parsing. Required string and integer parameters consume the next
token even if it begins with a dash. Omitting that token is an error. Long
options also accept `--name=value`. For optional parameters, an option-like
next token is left for the parser. To supply such a value, use the equals form.

`:list t` collects repeated values in command-line order. A list option
requires at least one value unless `:optional t` is specified. Negating a
list option clears its accumulated values. Optional list options that were
never mentioned are absent from the result unless given an `:initial-value`.

By default, the option plist uses the first spelling, uppercased as a keyword.
An explicit `:action nil` discards the value. A keyword action selects another
plist key. A function action (including a named function designator) transforms
the value stored under the default key. For a list option the function receives
the collected list.

### Defining commands

The `define-command` macro may be used to simultaneously define the
following three functions which are useful for defining a function
which may be invoked from the command line.  For example, the
following invocation of `define-command` on `FOO` results in:

    (define-command foo (noun verb &spec +command-line-spec+ &aux scratch)
      "Usage: foo NOUN VERB [OPTIONS...]
    Do VERB to NOUN according to OPTIONS."
      #.(format nil "~%Built with ~a version ~a.~%"
                (lisp-implementation-type)
                (lisp-implementation-version))
      (declare (verbose))
      (when help (show-help-for-foo))
      #|...implementation...|#)

show-help-for-FOO
:   Prints help and option information for FOO to STDOUT and returns.

    The docstring passed to `define-command` becomes the help text
    printed before options.  A second docstring passed as the fourth
    argument to `define-command` is printed after the options.

run-FOO
:   Similar to the `main` example above this function is meant to be
    used as a `defsystem` `:entry-point`.  It runs FOO on the command
    line arguments by invoking `handle-command-line`.

FOO
:   The `&body` passed to `define-command` becomes the body of the FOO
    function.  The positional required command line arguments become
    named arguments to FOO and the command line options passed in
    behind the `&spec` keyword in the argument list become keyword
    arguments to FOO.  When supplied `:initial-value` properties of
    command lines become defaults of the corresponding keyword
    arguments.  When supplied function-valued `:action` properties of command line
    arguments have calls to their actions prepended to the body of the
    function.  Actions are only called when the keyword argument has a
    non-nil value.

    The macro-expanded prototype for FOO in this example would be the
    following.
    
        (DEFUN FOO (NOUN VERB &KEY B CHECK VERBOSE WARN HELP VERSION &AUX SCRATCH))

Examples
--------

For very simple examples of actual uses, see
my [tthsum](https://gitlab.common-lisp.net/frideau/tthsum/blob/master/main.lisp) clone in Lisp or
my [workout-timer](http://gitlab.common-lisp.net/frideau/workout-timer/blob/master/timer.lisp).

For a much more elaborate use, see [xcvb](http://gitlab.common-lisp.net/xcvb/xcvb)
— unhappily, XCVB has gone mostly unmaintained since 2012,
so the example might not be usefully runnable.


Homepage
--------

  <http://common-lisp.net/project/qitab/>


See also
--------

For a fancier take on the same general idea, see Didier Verna's CLON:

  <http://www.lrde.epita.fr/~didier/software/lisp/clon.php>

CLON has many more features than this library, but is much more complex and slightly less portable.
