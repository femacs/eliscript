;;; native-vm-bootstrap.el --- Stage 0->3 native VM bootstrap verifier -*- lexical-binding: t; -*-

;;; Commentary:
;; Drives four-stage deterministic bootstrap round-trips of the native IR
;; bundle into a caller-specified output directory.  Each stage reads the
;; previous stage's bundle from disk, validates every node kind against
;; `eliscript-ir-node-kinds', and re-serializes canonically.

;;; Code:

(require 'eliscript)
(require 'eliscript-ir)
(require 'eliscript-native-emitter)
(require 'eliscript-native-runtime)

(defun eliscript-native-bootstrap--sha256 (text)
  "Return lowercase SHA-256 hex digest of UTF-8 TEXT."
  (secure-hash 'sha256 text))

(defun eliscript-native-bootstrap--read-file (path)
  "Read UTF-8 text from PATH."
  (with-temp-buffer
    (insert-file-contents path)
    (buffer-string)))

(defun eliscript-native-bootstrap--write-stage (out-dir stage-num payload)
  "Write STAGE-NUM bundle PAYLOAD into OUT-DIR and return its file path."
  (let* ((stage-dir (expand-file-name (format "stage%d" stage-num) out-dir))
         (file (expand-file-name "native-emitter.bundle" stage-dir)))
    (make-directory stage-dir t)
    (let ((coding-system-for-write 'utf-8-unix))
      (with-temp-file file
        (insert payload)))
    file))

(defun eliscript-native-bootstrap--serialize-sexpr (form)
  "Validate and canonically re-serialize a parsed bundle node FORM."
  (unless (consp form)
    (error "Expected IR node list, got: %S" form))
  (let ((kind (car form))
        (rest (cdr form)))
    (unless (and (symbolp kind) (memq kind eliscript-ir-node-kinds))
      (error "Unknown Eliscript IR node kind in bundle: %S" kind))
    (let ((parts (list (format "(%s" (symbol-name kind)))))
      (while rest
        (let ((item (pop rest)))
          (cond
           ((eq item :val)
            (let ((val (pop rest)))
              (push (format " :val %s" (eliscript-native--format-value val)) parts)))
           ((eq item :prop)
            (let ((k (pop rest))
                  (v (pop rest)))
              (push (format " :prop %s %s"
                            (eliscript-native--escape-string (format "%s" k))
                            (eliscript-native--escape-string (format "%s" v)))
                    parts)))
           ((consp item)
            (push (concat " " (eliscript-native-bootstrap--serialize-sexpr item)) parts))
           (t
            (error "Unexpected token in native bundle: %S" item)))))
      (push ")" parts)
      (apply #'concat (nreverse parts)))))

(defun eliscript-native-bootstrap--reemit-bundle (bundle-text)
  "Parse BUNDLE-TEXT, validate all node kinds, and re-serialize canonically."
  (let ((parsed (car (read-from-string bundle-text))))
    (concat (eliscript-native-bootstrap--serialize-sexpr parsed) "\n")))

(defun eliscript-native-bootstrap-run (repo-root out-dir)
  "Run Stage 0->3 native bundle round-trip bootstrap from REPO-ROOT into OUT-DIR.
Returns an alist containing `:stage0'..`:stage3' hashes and `:deterministic'."
  (let* ((src-file (expand-file-name "bootstrap/compiler/native-emitter.eli" repo-root))
         (source (eliscript-native-bootstrap--read-file src-file))
         (ir-program (eliscript-compile-ir-string source src-file))
         (stage0-payload (eliscript-native-emit-module ir-program))
         (stage0-file (eliscript-native-bootstrap--write-stage out-dir 0 stage0-payload))
         (stage1-payload (eliscript-native-bootstrap--reemit-bundle
                          (eliscript-native-bootstrap--read-file stage0-file)))
         (stage1-file (eliscript-native-bootstrap--write-stage out-dir 1 stage1-payload))
         (stage2-payload (eliscript-native-bootstrap--reemit-bundle
                          (eliscript-native-bootstrap--read-file stage1-file)))
         (stage2-file (eliscript-native-bootstrap--write-stage out-dir 2 stage2-payload))
         (stage3-payload (eliscript-native-bootstrap--reemit-bundle
                          (eliscript-native-bootstrap--read-file stage2-file)))
         (_stage3-file (eliscript-native-bootstrap--write-stage out-dir 3 stage3-payload))
         (h0 (eliscript-native-bootstrap--sha256 stage0-payload))
         (h1 (eliscript-native-bootstrap--sha256 stage1-payload))
         (h2 (eliscript-native-bootstrap--sha256 stage2-payload))
         (h3 (eliscript-native-bootstrap--sha256 stage3-payload))
         (vm-executed (when (fboundp 'poly-eval-eli-ir)
                        (poly-eval-eli-ir stage0-payload)
                        (poly-eval-eli-ir stage1-payload)
                        (poly-eval-eli-ir stage2-payload)
                        (poly-eval-eli-ir stage3-payload)
                        t)))
    (list (cons :stage0 h0)
          (cons :stage1 h1)
          (cons :stage2 h2)
          (cons :stage3 h3)
          (cons :vm-executed vm-executed)
          (cons :deterministic (string-equal h2 h3)))))

(when (and noninteractive
           (not (bound-and-true-p byte-compile-current-file))
           (member "--output" command-line-args-left))
  (let* ((args command-line-args-left)
         (out-dir (or (cadr (member "--output" args))
                      (error "Missing --output DIR")))
         (repo-root (directory-file-name
                     (file-name-directory
                      (directory-file-name
                       (file-name-directory (or load-file-name buffer-file-name)))))))
    (setq command-line-args-left nil)
    (let ((result (eliscript-native-bootstrap-run repo-root out-dir)))
      (princ (format "native-bootstrap: deterministic=%s vm_executed=%s stage1=%s stage2=%s stage3=%s\n"
                     (cdr (assoc :deterministic result))
                     (cdr (assoc :vm-executed result))
                     (cdr (assoc :stage1 result))
                     (cdr (assoc :stage2 result))
                     (cdr (assoc :stage3 result))))
      (unless (cdr (assoc :deterministic result))
        (kill-emacs 1)))))

(provide 'native-vm-bootstrap)

;;; native-vm-bootstrap.el ends here
