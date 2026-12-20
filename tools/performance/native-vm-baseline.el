;;; native-vm-baseline.el --- Baseline timer for Eliscript native bundle emission -*- lexical-binding: t; -*-

;;; Commentary:
;; Measures IR compilation and native bundle emission time for
;; `bootstrap/compiler/native-emitter.eli' and prints a compact JSON summary.

;;; Code:

(require 'eliscript)
(require 'eliscript-native-emitter)

(defun eliscript-native-bench-run (repo-root)
  "Measure native emission duration inside REPO-ROOT and return JSON."
  (let* ((file (expand-file-name "bootstrap/compiler/native-emitter.eli" repo-root))
         (source (with-temp-buffer
                   (insert-file-contents file)
                   (buffer-string)))
         (t0 (* 1000.0 (float-time)))
         (bundle (eliscript-compile-native-string source file))
         (elapsed (- (* 1000.0 (float-time)) t0)))
    (format "{\"file\":\"bootstrap/compiler/native-emitter.eli\",\"bundle_bytes\":%d,\"emit_ms\":%.3f}"
            (length bundle)
            elapsed)))

(when noninteractive
  (let ((repo-root (directory-file-name
                    (file-name-directory
                     (directory-file-name
                      (file-name-directory
                       (directory-file-name
                        (file-name-directory (or load-file-name buffer-file-name)))))))))
    (princ (eliscript-native-bench-run repo-root))
    (princ "\n")))

(provide 'native-vm-baseline)

;;; native-vm-baseline.el ends here
