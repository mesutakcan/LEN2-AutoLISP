; LEN2 AutoLISP
; ------------------------------------------------
; Lengthen or shorten open 2D objects at both ends in AutoCAD
; ------------------------------------------------
; - LINE, ARC, elliptical arc, open LWPOLYLINE and 2D POLYLINE
; - Closed objects, 3D objects, curve fitted polylines
;   and locked layers are not processed
; - A negative value shortens; short end segments of polylines are removed
; - An extension that closes the gap turns an arc into a circle
;   and an elliptical arc into a full ellipse
; - The last distance is remembered during the session
; ------------------------------------------------
; v1.0
; 28/12/2026
;-------------------------------------------------
; Mesut Akcan
; makcan@gmail.com
; https://mesutakcan.blogspot.com
; https://www.youtube.com/@mesutakcan
;-------------------------------------------------

(defun c:LEN2 (/ *error* opened ext tmp ss i ent enx typ ok done echo closed) 
  (defun *error* (msg) 
    (if opened (command-s "_.UNDO" "_End"))
    (if echo (setvar "CMDECHO" echo))
    (if (not (wcmatch (strcase msg) "*BREAK*,*CANCEL*,*EXIT*")) 
      (princ (strcat "\nError: " msg))
    )
    (princ)
  )

  (if (null *len2:dist*) (setq *len2:dist* 3.0))
  (initget 2)
  (if (setq tmp (getdist (strcat "\nExtension distance <" (rtos *len2:dist*) ">: "))) 
    (setq *len2:dist* tmp)
  )
  (setq ext *len2:dist*)

  (princ (strcat "\nSelect objects to " (if (< ext 0.0) "shorten" "lengthen") ": "))
  (if 
    (setq ss (ssget "_:L" 
                    '((-4 . "<OR")
                      (0 . "LINE,ARC,ELLIPSE")
                      (-4 . "<AND")
                      (0 . "LWPOLYLINE,POLYLINE")
                      ; closed, curve/spline fit, 3D and mesh bits
                      (-4 . "<NOT")
                      (-4 . "&")
                      (70 . 95)
                      (-4 . "NOT>")
                      (-4 . "AND>")
                      (-4 . "OR>")
                     )
             )
    )
    (progn 
      (setq echo (getvar "CMDECHO"))
      (setvar "CMDECHO" 0)
      (command "_.UNDO" "_Begin")
      (setq opened T
            i      0
            done   0
            closed 0
      )
      (repeat (sslength ss) 
        (setq ent (ssname ss i)
              enx (entget ent)
              typ (cdr (assoc 0 enx))
              ok  (cond 
                    ((= typ "LINE") (len2:line enx ext))
                    ((= typ "ARC") (len2:arc enx ext))
                    ((= typ "ELLIPSE") (len2:ellipse enx ext))
                    ((= typ "LWPOLYLINE") (len2:lwpoly enx ext))
                    ((= typ "POLYLINE") (len2:poly ent ext))
                  )
        )
        (if ok (setq done (1+ done)))
        (setq i (1+ i))
      )
      (command "_.UNDO" "_End")
      (setvar "CMDECHO" echo)
      (setq opened nil)
      (if (> done 0) 
        (princ 
          (strcat "\n" 
                  (itoa done)
                  " object(s) "
                  (if (< ext 0.0) "shortened" "lengthened")
                  " by "
                  (rtos (abs ext))
                  " at each end."
          )
        )
        (princ "\nNo objects were modified.")
      )
      (if (> closed 0) 
        (princ (strcat "\n" (itoa closed) " object(s) became closed shapes."))
      )
      (if (< done (sslength ss)) 
        (princ (strcat "\n" (itoa (- (sslength ss) done)) " unsuitable object(s) skipped."))
      )
    )
    (princ "\nNo suitable objects selected.")
  )
  (princ)
)

; Sweep angle from a1 to a2 (0 - 2pi)
(defun len2:span (a1 a2) 
  (rem (+ (- a2 a1) pi pi) (+ pi pi))
)

(defun len2:line (enx ext / p1 p2 d v) 
  (setq p1 (cdr (assoc 10 enx))
        p2 (cdr (assoc 11 enx))
        d  (distance p1 p2)
  )
  (if 
    (and (equal (caddr p1) (caddr p2) 1e-8) 
         (> d 1e-8)
         (> (+ d ext ext) 1e-8)
    )
    (progn 
      (setq v (mapcar '(lambda (a b) (* (- b a) (/ ext d))) p1 p2))
      (entmod 
        (subst (cons 10 (mapcar '- p1 v)) 
               (assoc 10 enx)
               (subst (cons 11 (mapcar '+ p2 v)) (assoc 11 enx) enx)
        )
      )
    )
  )
)

(defun len2:arc (enx ext / r a1 a2 da len ent) 
  (setq r   (cdr (assoc 40 enx))
        a1  (cdr (assoc 50 enx))
        a2  (cdr (assoc 51 enx))
        da  (/ ext r)
        len (+ (len2:span a1 a2) da da)
        ent (cdr (assoc -1 enx))
  )
  (cond 
    ((<= len 1e-8) nil)
    ((< len (- (+ pi pi) 1e-8))
     (entmod 
       (subst (cons 50 (- a1 da)) 
              (assoc 50 enx)
              (subst (cons 51 (+ a2 da)) (assoc 51 enx) enx)
       )
     )
    )
    ; The DXF type cannot be changed, so a circle replaces the arc
    ((entmake 
       (vl-remove-if 
         '(lambda (g) (or (member (car g) '(50 51)) (equal g '(100 . "AcDbArc"))))
         (subst '(0 . "CIRCLE") '(0 . "ARC") (len2:clean (entget ent '("*"))))
       )
     )
     (entdel ent)
     (setq closed (1+ closed))
    )
  )
)

; Advances an ellipse parameter by arc length s
; Steps of 0.001 rad, at most one full turn
(defun len2:walk (u s a b / dt len n d speed) 
  (defun speed (x) 
    (sqrt (+ (expt (* a (sin x)) 2) (expt (* b (cos x)) 2)))
  )
  (setq dt  (if (< s 0.0) -0.001 0.001)
        len (abs s)
        n   0
  )
  (while 
    (and (< n 6284) 
         (> len (setq d (* 0.001 (speed (+ u (/ dt 2.0))))))
    )
    (setq len (- len d)
          u   (+ u dt)
          n   (1+ n)
    )
  )
  (+ u (* dt (/ len d)))
)

(defun len2:ellipse (enx ext / a b a1 a2 span n1 n2 len) 
  (setq a    (distance '(0.0 0.0 0.0) (cdr (assoc 11 enx)))
        b    (* a (cdr (assoc 40 enx)))
        a1   (cdr (assoc 41 enx))
        a2   (cdr (assoc 42 enx))
        span (len2:span a1 a2)
  )
  (if (< 1e-6 span (- (+ pi pi) 1e-6))  ; skip full ellipses
    (progn 
      (setq n1  (len2:walk a1 (- ext) a b)
            n2  (len2:walk a2 ext a b)
            len (+ span (- a1 n1) (- n2 a2))
      )
      (cond 
        ((<= len 1e-8) nil)
        ((< len (- (+ pi pi) 1e-6))
         (entmod 
           (subst (cons 41 (len2:span 0.0 n1)) 
                  (assoc 41 enx)
                  (subst (cons 42 (len2:span 0.0 n2)) (assoc 42 enx) enx)
           )
         )
        )
        ((entmod 
           (subst '(41 . 0.0) 
                  (assoc 41 enx)
                  (subst (cons 42 (+ pi pi)) (assoc 42 enx) enx)
           )
         )
         (setq closed (1+ closed))
        )
      )
    )
  )
)

; p is fixed, q is the moving end, blg is the bulge p -> q. Returns (new-q new-bulge)
(defun len2:tip (p q blg ext / c th th2 r cen) 
  (setq c (distance p q))
  (cond 
    ((<= c 1e-8) nil)
    ((equal blg 0.0 1e-10)
     (if (> (+ c ext) 1e-8) 
       (list (polar p (angle p q) (+ c ext)) 0.0)
     )
    )
    (T
     (setq th  (* 4.0 (atan blg))
           r   (/ c 2.0 (sin (/ th 2.0))) ; signed radius
           th2 (+ th (/ ext r))
     )
     (if (and (> (* th th2) 0.0) (< (abs th2) (+ pi pi))) 
       (progn 
         (setq cen (polar p (+ (angle p q) (/ (- pi th) 2.0)) r))
         (list (polar cen (+ (angle cen p) th2) (abs r)) 
               (/ (sin (/ th2 4.0)) (cos (/ th2 4.0)))
         )
       )
     )
    )
  )
)

(defun len2:seglen (p q blg / c th) 
  (setq c (distance p q))
  (if (or (equal blg 0.0 1e-10) (<= c 1e-8)) 
    c
    (progn 
      (setq th (* 4.0 (atan blg)))
      (abs (/ (* c th) 2.0 (sin (/ th 2.0))))
    )
  )
)

; Processes the first end. Vertex: (index point bulge)
; When shortening, a too short end segment is removed and the rest is taken from the next one.
(defun len2:head (chain ext / len res) 
  (while 
    (and (< ext 0.0) 
         (cdr chain)
         (<= (setq len (len2:seglen (cadr (car chain)) (cadr (cadr chain)) (caddr (car chain)))) 
             (- 1e-8 ext)
         )
    )
    (setq ext   (+ ext len)
          chain (cdr chain)
    )
  )
  (if 
    (and (cdr chain) 
         (setq res (len2:tip (cadr (cadr chain)) (cadr (car chain)) (- (caddr (car chain))) ext))
    )
    (cons (list (car (car chain)) (car res) (- (cadr res))) (cdr chain))
  )
)

; Reverses the vertex order and shifts the bulges to match
(defun len2:rev (chain / prev res) 
  (setq prev 0.0)
  (foreach v chain 
    (setq res  (cons (list (car v) (cadr v) prev) res)
          prev (- (caddr v))
    )
  )
  res
)

; Returns the new vertex chain or nil
(defun len2:ends (pts blg ext / i chain) 
  (setq i     -1
        chain (mapcar '(lambda (p b) (list (setq i (1+ i)) p b)) pts blg)
  )
  (if 
    (and (setq chain (len2:head chain ext)) 
         (setq chain (len2:head (len2:rev chain) ext))
    )
    (len2:rev chain)
  )
)

(defun len2:values (code data / res) 
  (foreach g data 
    (if (= (car g) code) (setq res (cons (cdr g) res)))
  )
  (reverse res)
)

(defun len2:set (code val data) 
  (subst (cons code val) (assoc code data) data)
)

(defun len2:vertex (data v) 
  (len2:set 10 (cadr v) (len2:set 42 (caddr v) data))
)

(defun len2:lwpoly (enx ext / head blk blocks tail chain) 
  ; split the entity list into header, vertex blocks and tail
  (foreach g enx 
    (cond 
      ((= (car g) 10)
       (if blk (setq blocks (cons (reverse blk) blocks)))
       (setq blk (list g))
      )
      ((not blk) (setq head (cons g head)))
      ((member (car g) '(40 41 42 91)) (setq blk (cons g blk)))
      (T (setq tail (cons g tail)))
    )
  )
  (setq blocks (reverse (cons (reverse blk) blocks)))
  (if (setq chain (len2:ends (len2:values 10 enx) (len2:values 42 enx) ext)) 
    (entmod 
      (append 
        (len2:set 90 (length chain) (reverse head))
        (apply 'append (mapcar '(lambda (v) (len2:vertex (nth (car v) blocks) v)) chain))
        (reverse tail)
      )
    )
  )
)

(defun len2:clean (data) 
  (vl-remove-if '(lambda (g) (member (car g) '(-1 -2 5 102 330 360))) data)
)

; entmod cannot remove a 2D POLYLINE vertex, so the entity is recreated
(defun len2:remake (ent verts seqend) 
  (if 
    (and (entmake (len2:clean (entget ent '("*")))) 
         (vl-every '(lambda (x) (entmake (len2:clean x))) verts)
         (entmake (len2:clean (entget seqend '("*"))))
    )
    (entdel ent)
    (entmake)
  )
)   ; cancels the incomplete entity

(defun len2:poly (ent ext / v d lst chain new) 
  (setq v (entnext ent))
  (while (= (cdr (assoc 0 (setq d (entget v '("*"))))) "VERTEX") 
    (setq lst (cons d lst)
          v   (entnext v)
    )
  )
  (setq lst (reverse lst))
  (if 
    (setq chain (len2:ends 
                  (mapcar '(lambda (x) (cdr (assoc 10 x))) lst)
                  (mapcar '(lambda (x) (cdr (assoc 42 x))) lst)
                  ext
                )
    )
    (progn 
      (setq new (mapcar '(lambda (c) (len2:vertex (nth (car c) lst) c)) chain))
      (if (= (length new) (length lst)) 
        (progn 
          (foreach x new (entmod x))
          (entupd ent)
        )
        (len2:remake ent new v)
      )
    )
  )
)

(princ "\nLEN2 loaded. Lengthens open 2D objects at both ends. Command: LEN2")
(princ)
