;;; native-vm-baseline.el --- Baseline timer for Eliscript native bundle emission -*- lexical-binding: t; -*-

;;; Commentary:
;; Measures IR compilation and native bundle emission time for
;; `bootstrap/compiler/native-emitter.eli' and prints a compact JSON summary.

;;; Code:

(require 'eliscript)
(require 'eliscript-native-emitter)

(defun eliscript-native-bench-run (repo-root &optional rel-path)
  "Measure native emission duration inside REPO-ROOT for REL-PATH and return JSON."
  (let* ((target (or rel-path "bootstrap/compiler/native-emitter.eli"))
         (file (expand-file-name target repo-root))
         (source (with-temp-buffer
                   (insert-file-contents file)
                   (buffer-string)))
         (t0 (* 1000.0 (float-time)))
         (bundle (eliscript-compile-native-string source file))
         (elapsed (- (* 1000.0 (float-time)) t0))
         (vm-eval-ms (when (fboundp 'poly-eval-eli-ir)
                       (let ((tv0 (* 1000.0 (float-time))))
                         (poly-eval-eli-ir bundle)
                         (- (* 1000.0 (float-time)) tv0)))))
    (format "{\"file\":\"%s\",\"bundle_bytes\":%d,\"emit_ms\":%.3f,\"vm_eval_ms\":%s}"
            target
            (length bundle)
            elapsed
            (if vm-eval-ms (format "%.3f" vm-eval-ms) "null"))))

(when noninteractive
  (let* ((repo-root (directory-file-name
                     (file-name-directory
                      (directory-file-name
                       (file-name-directory
                        (directory-file-name
                         (file-name-directory (or load-file-name buffer-file-name))))))))
         (rel-file (let ((m (member "--file" command-line-args-left)))
                     (when m (cadr m)))))
    (setq command-line-args-left nil)
    (princ (eliscript-native-bench-run repo-root rel-file))
    (princ "\n")))

(provide 'native-vm-baseline)

;;; native-vm-baseline.el ends here
