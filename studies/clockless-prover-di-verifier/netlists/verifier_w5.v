
module verifier_di(rst, x0, x1, dbl, ack, r0, r1, r2);
  input rst;
  wire rst;
  input [4:0] x0;
  wire [4:0] x0;
  input [4:0] x1;
  wire [4:0] x1;
  input dbl;
  wire dbl;
  output ack;
  wire ack;
  output r0;
  wire r0;
  output r1;
  wire r1;
  output r2;
  wire r2;
  wire [4:0] cf;
  wire [4:0] ct;
  wire [4:0] dn;
  wire \s[0].u.cf ;
  wire \s[0].u.cf0 ;
  wire \s[0].u.cf1 ;
  wire \s[0].u.cf2 ;
  wire \s[0].u.cif ;
  wire \s[0].u.cit ;
  wire \s[0].u.ct ;
  wire \s[0].u.ct0 ;
  wire \s[0].u.ct1 ;
  wire \s[0].u.dn ;
  wire \s[0].u.dnb ;
  wire \s[0].u.done ;
  wire \s[0].u.k0 ;
  wire \s[0].u.k01 ;
  wire \s[0].u.k1 ;
  wire \s[0].u.k2 ;
  wire \s[0].u.kc ;
  wire \s[0].u.kc0 ;
  wire \s[0].u.kc1 ;
  wire \s[0].u.ks ;
  wire \s[0].u.ks0 ;
  wire \s[0].u.ks1 ;
  wire \s[0].u.m00 ;
  wire \s[0].u.m01 ;
  wire \s[0].u.m02 ;
  wire \s[0].u.m10 ;
  wire \s[0].u.m11 ;
  wire \s[0].u.m12 ;
  wire \s[0].u.mcf ;
  wire \s[0].u.mct ;
  wire \s[0].u.msf ;
  wire \s[0].u.mst ;
  wire \s[0].u.q0 ;
  wire \s[0].u.q1 ;
  wire \s[0].u.q2 ;
  wire \s[0].u.rst ;
  wire \s[0].u.sf ;
  wire \s[0].u.sf0 ;
  wire \s[0].u.sf1 ;
  wire \s[0].u.st ;
  wire \s[0].u.st0 ;
  wire \s[0].u.st1 ;
  wire \s[0].u.t0 ;
  wire \s[0].u.t1 ;
  wire \s[0].u.t1a ;
  wire \s[0].u.t1b ;
  wire \s[0].u.t1r ;
  wire \s[0].u.t2 ;
  wire \s[0].u.tr ;
  wire \s[0].u.tsf ;
  wire \s[0].u.tst ;
  wire \s[0].u.wm ;
  wire \s[0].u.wq ;
  wire \s[0].u.x0 ;
  wire \s[0].u.x1 ;
  wire \s[0].u.xd ;
  wire \s[0].u.y0 ;
  wire \s[0].u.y1 ;
  wire \s[0].u.y2 ;
  wire \s[0].u.zif ;
  wire \s[0].u.zit ;
  wire \s[0].u.zt ;
  wire \s[1].u.cf ;
  wire \s[1].u.cf0 ;
  wire \s[1].u.cf1 ;
  wire \s[1].u.cf2 ;
  wire \s[1].u.cif ;
  wire \s[1].u.cit ;
  wire \s[1].u.ct ;
  wire \s[1].u.ct0 ;
  wire \s[1].u.ct1 ;
  wire \s[1].u.dn ;
  wire \s[1].u.dnb ;
  wire \s[1].u.done ;
  wire \s[1].u.k0 ;
  wire \s[1].u.k01 ;
  wire \s[1].u.k1 ;
  wire \s[1].u.k2 ;
  wire \s[1].u.kc ;
  wire \s[1].u.kc0 ;
  wire \s[1].u.kc1 ;
  wire \s[1].u.ks ;
  wire \s[1].u.ks0 ;
  wire \s[1].u.ks1 ;
  wire \s[1].u.m00 ;
  wire \s[1].u.m01 ;
  wire \s[1].u.m02 ;
  wire \s[1].u.m10 ;
  wire \s[1].u.m11 ;
  wire \s[1].u.m12 ;
  wire \s[1].u.mcf ;
  wire \s[1].u.mct ;
  wire \s[1].u.msf ;
  wire \s[1].u.mst ;
  wire \s[1].u.q0 ;
  wire \s[1].u.q1 ;
  wire \s[1].u.q2 ;
  wire \s[1].u.rst ;
  wire \s[1].u.sf ;
  wire \s[1].u.sf0 ;
  wire \s[1].u.sf1 ;
  wire \s[1].u.st ;
  wire \s[1].u.st0 ;
  wire \s[1].u.st1 ;
  wire \s[1].u.t0 ;
  wire \s[1].u.t1 ;
  wire \s[1].u.t1a ;
  wire \s[1].u.t1b ;
  wire \s[1].u.t1r ;
  wire \s[1].u.t2 ;
  wire \s[1].u.tr ;
  wire \s[1].u.tsf ;
  wire \s[1].u.tst ;
  wire \s[1].u.wm ;
  wire \s[1].u.wq ;
  wire \s[1].u.x0 ;
  wire \s[1].u.x1 ;
  wire \s[1].u.xd ;
  wire \s[1].u.y0 ;
  wire \s[1].u.y1 ;
  wire \s[1].u.y2 ;
  wire \s[1].u.zif ;
  wire \s[1].u.zit ;
  wire \s[1].u.zt ;
  wire \s[2].u.cf ;
  wire \s[2].u.cf0 ;
  wire \s[2].u.cf1 ;
  wire \s[2].u.cf2 ;
  wire \s[2].u.cif ;
  wire \s[2].u.cit ;
  wire \s[2].u.ct ;
  wire \s[2].u.ct0 ;
  wire \s[2].u.ct1 ;
  wire \s[2].u.dn ;
  wire \s[2].u.dnb ;
  wire \s[2].u.done ;
  wire \s[2].u.k0 ;
  wire \s[2].u.k01 ;
  wire \s[2].u.k1 ;
  wire \s[2].u.k2 ;
  wire \s[2].u.kc ;
  wire \s[2].u.kc0 ;
  wire \s[2].u.kc1 ;
  wire \s[2].u.ks ;
  wire \s[2].u.ks0 ;
  wire \s[2].u.ks1 ;
  wire \s[2].u.m00 ;
  wire \s[2].u.m01 ;
  wire \s[2].u.m02 ;
  wire \s[2].u.m10 ;
  wire \s[2].u.m11 ;
  wire \s[2].u.m12 ;
  wire \s[2].u.mcf ;
  wire \s[2].u.mct ;
  wire \s[2].u.msf ;
  wire \s[2].u.mst ;
  wire \s[2].u.q0 ;
  wire \s[2].u.q1 ;
  wire \s[2].u.q2 ;
  wire \s[2].u.rst ;
  wire \s[2].u.sf ;
  wire \s[2].u.sf0 ;
  wire \s[2].u.sf1 ;
  wire \s[2].u.st ;
  wire \s[2].u.st0 ;
  wire \s[2].u.st1 ;
  wire \s[2].u.t0 ;
  wire \s[2].u.t1 ;
  wire \s[2].u.t1a ;
  wire \s[2].u.t1b ;
  wire \s[2].u.t1r ;
  wire \s[2].u.t2 ;
  wire \s[2].u.tr ;
  wire \s[2].u.tsf ;
  wire \s[2].u.tst ;
  wire \s[2].u.wm ;
  wire \s[2].u.wq ;
  wire \s[2].u.x0 ;
  wire \s[2].u.x1 ;
  wire \s[2].u.xd ;
  wire \s[2].u.y0 ;
  wire \s[2].u.y1 ;
  wire \s[2].u.y2 ;
  wire \s[2].u.zif ;
  wire \s[2].u.zit ;
  wire \s[2].u.zt ;
  wire \s[3].u.cf ;
  wire \s[3].u.cf0 ;
  wire \s[3].u.cf1 ;
  wire \s[3].u.cf2 ;
  wire \s[3].u.cif ;
  wire \s[3].u.cit ;
  wire \s[3].u.ct ;
  wire \s[3].u.ct0 ;
  wire \s[3].u.ct1 ;
  wire \s[3].u.dn ;
  wire \s[3].u.dnb ;
  wire \s[3].u.done ;
  wire \s[3].u.k0 ;
  wire \s[3].u.k01 ;
  wire \s[3].u.k1 ;
  wire \s[3].u.k2 ;
  wire \s[3].u.kc ;
  wire \s[3].u.kc0 ;
  wire \s[3].u.kc1 ;
  wire \s[3].u.ks ;
  wire \s[3].u.ks0 ;
  wire \s[3].u.ks1 ;
  wire \s[3].u.m00 ;
  wire \s[3].u.m01 ;
  wire \s[3].u.m02 ;
  wire \s[3].u.m10 ;
  wire \s[3].u.m11 ;
  wire \s[3].u.m12 ;
  wire \s[3].u.mcf ;
  wire \s[3].u.mct ;
  wire \s[3].u.msf ;
  wire \s[3].u.mst ;
  wire \s[3].u.q0 ;
  wire \s[3].u.q1 ;
  wire \s[3].u.q2 ;
  wire \s[3].u.rst ;
  wire \s[3].u.sf ;
  wire \s[3].u.sf0 ;
  wire \s[3].u.sf1 ;
  wire \s[3].u.st ;
  wire \s[3].u.st0 ;
  wire \s[3].u.st1 ;
  wire \s[3].u.t0 ;
  wire \s[3].u.t1 ;
  wire \s[3].u.t1a ;
  wire \s[3].u.t1b ;
  wire \s[3].u.t1r ;
  wire \s[3].u.t2 ;
  wire \s[3].u.tr ;
  wire \s[3].u.tsf ;
  wire \s[3].u.tst ;
  wire \s[3].u.wm ;
  wire \s[3].u.wq ;
  wire \s[3].u.x0 ;
  wire \s[3].u.x1 ;
  wire \s[3].u.xd ;
  wire \s[3].u.y0 ;
  wire \s[3].u.y1 ;
  wire \s[3].u.y2 ;
  wire \s[3].u.zif ;
  wire \s[3].u.zit ;
  wire \s[3].u.zt ;
  wire \s[4].u.cf ;
  wire \s[4].u.cf0 ;
  wire \s[4].u.cf1 ;
  wire \s[4].u.cf2 ;
  wire \s[4].u.cif ;
  wire \s[4].u.cit ;
  wire \s[4].u.ct ;
  wire \s[4].u.ct0 ;
  wire \s[4].u.ct1 ;
  wire \s[4].u.dn ;
  wire \s[4].u.dnb ;
  wire \s[4].u.done ;
  wire \s[4].u.k0 ;
  wire \s[4].u.k01 ;
  wire \s[4].u.k1 ;
  wire \s[4].u.k2 ;
  wire \s[4].u.kc ;
  wire \s[4].u.kc0 ;
  wire \s[4].u.kc1 ;
  wire \s[4].u.ks ;
  wire \s[4].u.ks0 ;
  wire \s[4].u.ks1 ;
  wire \s[4].u.m00 ;
  wire \s[4].u.m01 ;
  wire \s[4].u.m02 ;
  wire \s[4].u.m10 ;
  wire \s[4].u.m11 ;
  wire \s[4].u.m12 ;
  wire \s[4].u.mcf ;
  wire \s[4].u.mct ;
  wire \s[4].u.msf ;
  wire \s[4].u.mst ;
  wire \s[4].u.q0 ;
  wire \s[4].u.q1 ;
  wire \s[4].u.q2 ;
  wire \s[4].u.rst ;
  wire \s[4].u.sf ;
  wire \s[4].u.sf0 ;
  wire \s[4].u.sf1 ;
  wire \s[4].u.st ;
  wire \s[4].u.st0 ;
  wire \s[4].u.st1 ;
  wire \s[4].u.t0 ;
  wire \s[4].u.t1 ;
  wire \s[4].u.t1a ;
  wire \s[4].u.t1b ;
  wire \s[4].u.t1r ;
  wire \s[4].u.t2 ;
  wire \s[4].u.tr ;
  wire \s[4].u.tsf ;
  wire \s[4].u.tst ;
  wire \s[4].u.wm ;
  wire \s[4].u.wq ;
  wire \s[4].u.x0 ;
  wire \s[4].u.x1 ;
  wire \s[4].u.xd ;
  wire \s[4].u.y0 ;
  wire \s[4].u.y1 ;
  wire \s[4].u.y2 ;
  wire \s[4].u.zif ;
  wire \s[4].u.zit ;
  wire \s[4].u.zt ;
  wire [4:0] \u_tree.d ;
  wire [9:1] \u_tree.h ;
  wire \u_tree.y ;
  wire [4:0] y0;
  wire [4:0] y1;
  wire [4:0] y2;
  wire [4:0] zt;
  g_or \s[0].u.u_cf  (
    .a(\s[0].u.cf0 ),
    .b(\s[0].u.cf2 ),
    .y(\s[0].u.cf )
  );
  g_or \s[0].u.u_cf0  (
    .a(\s[0].u.m00 ),
    .b(\s[0].u.m01 ),
    .y(\s[0].u.cf0 )
  );
  g_or \s[0].u.u_cf1  (
    .a(\s[0].u.y0 ),
    .b(\s[0].u.y1 ),
    .y(\s[0].u.cf1 )
  );
  g_or \s[0].u.u_cf2  (
    .a(\s[0].u.m10 ),
    .b(\s[0].u.cf1 ),
    .y(\s[0].u.cf2 )
  );
  g_or \s[0].u.u_ct  (
    .a(\s[0].u.ct0 ),
    .b(\s[0].u.ct1 ),
    .y(\s[0].u.ct )
  );
  g_or \s[0].u.u_ct0  (
    .a(\s[0].u.m02 ),
    .b(\s[0].u.m11 ),
    .y(\s[0].u.ct0 )
  );
  g_or \s[0].u.u_ct1  (
    .a(\s[0].u.m12 ),
    .b(\s[0].u.y2 ),
    .y(\s[0].u.ct1 )
  );
  g_or \s[0].u.u_dn  (
    .a(\s[0].u.done ),
    .b(\s[0].u.wq ),
    .y(\s[0].u.dn )
  );
  g_nor \s[0].u.u_dnb  (
    .a(\s[0].u.wm ),
    .b(\s[0].u.done ),
    .y(\s[0].u.dnb )
  );
  g_nor \s[0].u.u_done  (
    .a(\s[0].u.wq ),
    .b(\s[0].u.dnb ),
    .y(\s[0].u.done )
  );
  g_and \s[0].u.u_k0  (
    .a(\s[0].u.t0 ),
    .b(\s[0].u.q0 ),
    .y(\s[0].u.k0 )
  );
  g_or \s[0].u.u_k01  (
    .a(\s[0].u.k0 ),
    .b(\s[0].u.k1 ),
    .y(\s[0].u.k01 )
  );
  g_and \s[0].u.u_k1  (
    .a(\s[0].u.t1 ),
    .b(\s[0].u.q1 ),
    .y(\s[0].u.k1 )
  );
  g_and \s[0].u.u_k2  (
    .a(\s[0].u.t2 ),
    .b(\s[0].u.q2 ),
    .y(\s[0].u.k2 )
  );
  g_or \s[0].u.u_kc  (
    .a(\s[0].u.kc0 ),
    .b(\s[0].u.kc1 ),
    .y(\s[0].u.kc )
  );
  g_and \s[0].u.u_kc0  (
    .a(\s[0].u.cit ),
    .b(\s[0].u.mct ),
    .y(\s[0].u.kc0 )
  );
  g_and \s[0].u.u_kc1  (
    .a(\s[0].u.cif ),
    .b(\s[0].u.mcf ),
    .y(\s[0].u.kc1 )
  );
  g_or \s[0].u.u_ks  (
    .a(\s[0].u.ks0 ),
    .b(\s[0].u.ks1 ),
    .y(\s[0].u.ks )
  );
  g_and \s[0].u.u_ks0  (
    .a(\s[0].u.st ),
    .b(\s[0].u.mst ),
    .y(\s[0].u.ks0 )
  );
  g_and \s[0].u.u_ks1  (
    .a(\s[0].u.sf ),
    .b(\s[0].u.msf ),
    .y(\s[0].u.ks1 )
  );
  g_and \s[0].u.u_m00  (
    .a(\s[0].u.q0 ),
    .b(x0[0]),
    .y(\s[0].u.m00 )
  );
  g_and \s[0].u.u_m01  (
    .a(\s[0].u.q1 ),
    .b(x0[0]),
    .y(\s[0].u.m01 )
  );
  g_and \s[0].u.u_m02  (
    .a(\s[0].u.q2 ),
    .b(x0[0]),
    .y(\s[0].u.m02 )
  );
  g_and \s[0].u.u_m10  (
    .a(\s[0].u.q0 ),
    .b(x1[0]),
    .y(\s[0].u.m10 )
  );
  g_and \s[0].u.u_m11  (
    .a(\s[0].u.q1 ),
    .b(x1[0]),
    .y(\s[0].u.m11 )
  );
  g_and \s[0].u.u_m12  (
    .a(\s[0].u.q2 ),
    .b(x1[0]),
    .y(\s[0].u.m12 )
  );
  g_nor \s[0].u.u_mcf  (
    .a(\s[0].u.cit ),
    .b(\s[0].u.mct ),
    .y(\s[0].u.mcf )
  );
  g_nor \s[0].u.u_mct  (
    .a(\s[0].u.cif ),
    .b(\s[0].u.mcf ),
    .y(\s[0].u.mct )
  );
  g_nor \s[0].u.u_msf  (
    .a(\s[0].u.st ),
    .b(\s[0].u.mst ),
    .y(\s[0].u.msf )
  );
  g_nor \s[0].u.u_mst  (
    .a(\s[0].u.sf ),
    .b(\s[0].u.msf ),
    .y(\s[0].u.mst )
  );
  g_nor4 \s[0].u.u_q0  (
    .a(\s[0].u.t1 ),
    .b(\s[0].u.t2 ),
    .c(\s[0].u.q1 ),
    .d(\s[0].u.q2 ),
    .y(\s[0].u.q0 )
  );
  g_nor4 \s[0].u.u_q1  (
    .a(\s[0].u.t0 ),
    .b(\s[0].u.t2 ),
    .c(\s[0].u.q0 ),
    .d(\s[0].u.q2 ),
    .y(\s[0].u.q1 )
  );
  g_nor4 \s[0].u.u_q2  (
    .a(\s[0].u.t0 ),
    .b(\s[0].u.t1 ),
    .c(\s[0].u.q0 ),
    .d(\s[0].u.q1 ),
    .y(\s[0].u.q2 )
  );
  g_or \s[0].u.u_sf  (
    .a(\s[0].u.sf0 ),
    .b(\s[0].u.sf1 ),
    .y(\s[0].u.sf )
  );
  g_or \s[0].u.u_sf0  (
    .a(\s[0].u.m00 ),
    .b(\s[0].u.m02 ),
    .y(\s[0].u.sf0 )
  );
  g_or \s[0].u.u_sf1  (
    .a(\s[0].u.m11 ),
    .b(\s[0].u.zif ),
    .y(\s[0].u.sf1 )
  );
  g_or \s[0].u.u_st  (
    .a(\s[0].u.st0 ),
    .b(\s[0].u.st1 ),
    .y(\s[0].u.st )
  );
  g_or \s[0].u.u_st0  (
    .a(\s[0].u.m01 ),
    .b(\s[0].u.m10 ),
    .y(\s[0].u.st0 )
  );
  g_or \s[0].u.u_st1  (
    .a(\s[0].u.m12 ),
    .b(\s[0].u.zit ),
    .y(\s[0].u.st1 )
  );
  g_and \s[0].u.u_t0  (
    .a(\s[0].u.tsf ),
    .b(\s[0].u.mcf ),
    .y(\s[0].u.t0 )
  );
  g_or \s[0].u.u_t1  (
    .a(\s[0].u.t1r ),
    .b(\s[0].u.t1b ),
    .y(\s[0].u.t1 )
  );
  g_and \s[0].u.u_t1a  (
    .a(\s[0].u.tst ),
    .b(\s[0].u.mcf ),
    .y(\s[0].u.t1a )
  );
  g_and \s[0].u.u_t1b  (
    .a(\s[0].u.tsf ),
    .b(\s[0].u.mct ),
    .y(\s[0].u.t1b )
  );
  g_or \s[0].u.u_t1r  (
    .a(\s[0].u.t1a ),
    .b(rst),
    .y(\s[0].u.t1r )
  );
  g_and \s[0].u.u_t2  (
    .a(\s[0].u.tst ),
    .b(\s[0].u.mct ),
    .y(\s[0].u.t2 )
  );
  g_nor3 \s[0].u.u_tr  (
    .a(\s[0].u.dnb ),
    .b(\s[0].u.wm ),
    .c(dbl),
    .y(\s[0].u.tr )
  );
  g_and \s[0].u.u_tsf  (
    .a(\s[0].u.msf ),
    .b(\s[0].u.tr ),
    .y(\s[0].u.tsf )
  );
  g_and \s[0].u.u_tst  (
    .a(\s[0].u.mst ),
    .b(\s[0].u.tr ),
    .y(\s[0].u.tst )
  );
  c2 \s[0].u.u_wm  (
    .a(\s[0].u.ks ),
    .b(\s[0].u.kc ),
    .q(\s[0].u.wm )
  );
  g_or \s[0].u.u_wq  (
    .a(\s[0].u.k01 ),
    .b(\s[0].u.k2 ),
    .y(\s[0].u.wq )
  );
  g_and \s[0].u.u_y0  (
    .a(\s[0].u.q0 ),
    .b(dbl),
    .y(\s[0].u.y0 )
  );
  g_and \s[0].u.u_y1  (
    .a(\s[0].u.q1 ),
    .b(dbl),
    .y(\s[0].u.y1 )
  );
  g_and \s[0].u.u_y2  (
    .a(\s[0].u.q2 ),
    .b(dbl),
    .y(\s[0].u.y2 )
  );
  g_or \s[0].u.u_zt  (
    .a(\s[0].u.y1 ),
    .b(\s[0].u.y2 ),
    .y(\s[0].u.zt )
  );
  g_or \s[1].u.u_cf  (
    .a(\s[1].u.cf0 ),
    .b(\s[1].u.cf2 ),
    .y(\s[1].u.cf )
  );
  g_or \s[1].u.u_cf0  (
    .a(\s[1].u.m00 ),
    .b(\s[1].u.m01 ),
    .y(\s[1].u.cf0 )
  );
  g_or \s[1].u.u_cf1  (
    .a(\s[1].u.y0 ),
    .b(\s[1].u.y1 ),
    .y(\s[1].u.cf1 )
  );
  g_or \s[1].u.u_cf2  (
    .a(\s[1].u.m10 ),
    .b(\s[1].u.cf1 ),
    .y(\s[1].u.cf2 )
  );
  g_or \s[1].u.u_ct  (
    .a(\s[1].u.ct0 ),
    .b(\s[1].u.ct1 ),
    .y(\s[1].u.ct )
  );
  g_or \s[1].u.u_ct0  (
    .a(\s[1].u.m02 ),
    .b(\s[1].u.m11 ),
    .y(\s[1].u.ct0 )
  );
  g_or \s[1].u.u_ct1  (
    .a(\s[1].u.m12 ),
    .b(\s[1].u.y2 ),
    .y(\s[1].u.ct1 )
  );
  g_or \s[1].u.u_dn  (
    .a(\s[1].u.done ),
    .b(\s[1].u.wq ),
    .y(\s[1].u.dn )
  );
  g_nor \s[1].u.u_dnb  (
    .a(\s[1].u.wm ),
    .b(\s[1].u.done ),
    .y(\s[1].u.dnb )
  );
  g_nor \s[1].u.u_done  (
    .a(\s[1].u.wq ),
    .b(\s[1].u.dnb ),
    .y(\s[1].u.done )
  );
  g_and \s[1].u.u_k0  (
    .a(\s[1].u.t0 ),
    .b(\s[1].u.q0 ),
    .y(\s[1].u.k0 )
  );
  g_or \s[1].u.u_k01  (
    .a(\s[1].u.k0 ),
    .b(\s[1].u.k1 ),
    .y(\s[1].u.k01 )
  );
  g_and \s[1].u.u_k1  (
    .a(\s[1].u.t1 ),
    .b(\s[1].u.q1 ),
    .y(\s[1].u.k1 )
  );
  g_and \s[1].u.u_k2  (
    .a(\s[1].u.t2 ),
    .b(\s[1].u.q2 ),
    .y(\s[1].u.k2 )
  );
  g_or \s[1].u.u_kc  (
    .a(\s[1].u.kc0 ),
    .b(\s[1].u.kc1 ),
    .y(\s[1].u.kc )
  );
  g_and \s[1].u.u_kc0  (
    .a(\s[0].u.ct ),
    .b(\s[1].u.mct ),
    .y(\s[1].u.kc0 )
  );
  g_and \s[1].u.u_kc1  (
    .a(\s[0].u.cf ),
    .b(\s[1].u.mcf ),
    .y(\s[1].u.kc1 )
  );
  g_or \s[1].u.u_ks  (
    .a(\s[1].u.ks0 ),
    .b(\s[1].u.ks1 ),
    .y(\s[1].u.ks )
  );
  g_and \s[1].u.u_ks0  (
    .a(\s[1].u.st ),
    .b(\s[1].u.mst ),
    .y(\s[1].u.ks0 )
  );
  g_and \s[1].u.u_ks1  (
    .a(\s[1].u.sf ),
    .b(\s[1].u.msf ),
    .y(\s[1].u.ks1 )
  );
  g_and \s[1].u.u_m00  (
    .a(\s[1].u.q0 ),
    .b(x0[1]),
    .y(\s[1].u.m00 )
  );
  g_and \s[1].u.u_m01  (
    .a(\s[1].u.q1 ),
    .b(x0[1]),
    .y(\s[1].u.m01 )
  );
  g_and \s[1].u.u_m02  (
    .a(\s[1].u.q2 ),
    .b(x0[1]),
    .y(\s[1].u.m02 )
  );
  g_and \s[1].u.u_m10  (
    .a(\s[1].u.q0 ),
    .b(x1[1]),
    .y(\s[1].u.m10 )
  );
  g_and \s[1].u.u_m11  (
    .a(\s[1].u.q1 ),
    .b(x1[1]),
    .y(\s[1].u.m11 )
  );
  g_and \s[1].u.u_m12  (
    .a(\s[1].u.q2 ),
    .b(x1[1]),
    .y(\s[1].u.m12 )
  );
  g_nor \s[1].u.u_mcf  (
    .a(\s[0].u.ct ),
    .b(\s[1].u.mct ),
    .y(\s[1].u.mcf )
  );
  g_nor \s[1].u.u_mct  (
    .a(\s[0].u.cf ),
    .b(\s[1].u.mcf ),
    .y(\s[1].u.mct )
  );
  g_nor \s[1].u.u_msf  (
    .a(\s[1].u.st ),
    .b(\s[1].u.mst ),
    .y(\s[1].u.msf )
  );
  g_nor \s[1].u.u_mst  (
    .a(\s[1].u.sf ),
    .b(\s[1].u.msf ),
    .y(\s[1].u.mst )
  );
  g_nor4 \s[1].u.u_q0  (
    .a(\s[1].u.t1 ),
    .b(\s[1].u.t2 ),
    .c(\s[1].u.q1 ),
    .d(\s[1].u.q2 ),
    .y(\s[1].u.q0 )
  );
  g_nor4 \s[1].u.u_q1  (
    .a(\s[1].u.t0 ),
    .b(\s[1].u.t2 ),
    .c(\s[1].u.q0 ),
    .d(\s[1].u.q2 ),
    .y(\s[1].u.q1 )
  );
  g_nor4 \s[1].u.u_q2  (
    .a(\s[1].u.t0 ),
    .b(\s[1].u.t1 ),
    .c(\s[1].u.q0 ),
    .d(\s[1].u.q1 ),
    .y(\s[1].u.q2 )
  );
  g_or \s[1].u.u_sf  (
    .a(\s[1].u.sf0 ),
    .b(\s[1].u.sf1 ),
    .y(\s[1].u.sf )
  );
  g_or \s[1].u.u_sf0  (
    .a(\s[1].u.m00 ),
    .b(\s[1].u.m02 ),
    .y(\s[1].u.sf0 )
  );
  g_or \s[1].u.u_sf1  (
    .a(\s[1].u.m11 ),
    .b(\s[0].u.y0 ),
    .y(\s[1].u.sf1 )
  );
  g_or \s[1].u.u_st  (
    .a(\s[1].u.st0 ),
    .b(\s[1].u.st1 ),
    .y(\s[1].u.st )
  );
  g_or \s[1].u.u_st0  (
    .a(\s[1].u.m01 ),
    .b(\s[1].u.m10 ),
    .y(\s[1].u.st0 )
  );
  g_or \s[1].u.u_st1  (
    .a(\s[1].u.m12 ),
    .b(\s[0].u.zt ),
    .y(\s[1].u.st1 )
  );
  g_and \s[1].u.u_t0  (
    .a(\s[1].u.tsf ),
    .b(\s[1].u.mcf ),
    .y(\s[1].u.t0 )
  );
  g_or \s[1].u.u_t1  (
    .a(\s[1].u.t1r ),
    .b(\s[1].u.t1b ),
    .y(\s[1].u.t1 )
  );
  g_and \s[1].u.u_t1a  (
    .a(\s[1].u.tst ),
    .b(\s[1].u.mcf ),
    .y(\s[1].u.t1a )
  );
  g_and \s[1].u.u_t1b  (
    .a(\s[1].u.tsf ),
    .b(\s[1].u.mct ),
    .y(\s[1].u.t1b )
  );
  g_or \s[1].u.u_t1r  (
    .a(\s[1].u.t1a ),
    .b(rst),
    .y(\s[1].u.t1r )
  );
  g_and \s[1].u.u_t2  (
    .a(\s[1].u.tst ),
    .b(\s[1].u.mct ),
    .y(\s[1].u.t2 )
  );
  g_nor3 \s[1].u.u_tr  (
    .a(\s[1].u.dnb ),
    .b(\s[1].u.wm ),
    .c(dbl),
    .y(\s[1].u.tr )
  );
  g_and \s[1].u.u_tsf  (
    .a(\s[1].u.msf ),
    .b(\s[1].u.tr ),
    .y(\s[1].u.tsf )
  );
  g_and \s[1].u.u_tst  (
    .a(\s[1].u.mst ),
    .b(\s[1].u.tr ),
    .y(\s[1].u.tst )
  );
  c2 \s[1].u.u_wm  (
    .a(\s[1].u.ks ),
    .b(\s[1].u.kc ),
    .q(\s[1].u.wm )
  );
  g_or \s[1].u.u_wq  (
    .a(\s[1].u.k01 ),
    .b(\s[1].u.k2 ),
    .y(\s[1].u.wq )
  );
  g_and \s[1].u.u_y0  (
    .a(\s[1].u.q0 ),
    .b(dbl),
    .y(\s[1].u.y0 )
  );
  g_and \s[1].u.u_y1  (
    .a(\s[1].u.q1 ),
    .b(dbl),
    .y(\s[1].u.y1 )
  );
  g_and \s[1].u.u_y2  (
    .a(\s[1].u.q2 ),
    .b(dbl),
    .y(\s[1].u.y2 )
  );
  g_or \s[1].u.u_zt  (
    .a(\s[1].u.y1 ),
    .b(\s[1].u.y2 ),
    .y(\s[1].u.zt )
  );
  g_or \s[2].u.u_cf  (
    .a(\s[2].u.cf0 ),
    .b(\s[2].u.cf2 ),
    .y(\s[2].u.cf )
  );
  g_or \s[2].u.u_cf0  (
    .a(\s[2].u.m00 ),
    .b(\s[2].u.m01 ),
    .y(\s[2].u.cf0 )
  );
  g_or \s[2].u.u_cf1  (
    .a(\s[2].u.y0 ),
    .b(\s[2].u.y1 ),
    .y(\s[2].u.cf1 )
  );
  g_or \s[2].u.u_cf2  (
    .a(\s[2].u.m10 ),
    .b(\s[2].u.cf1 ),
    .y(\s[2].u.cf2 )
  );
  g_or \s[2].u.u_ct  (
    .a(\s[2].u.ct0 ),
    .b(\s[2].u.ct1 ),
    .y(\s[2].u.ct )
  );
  g_or \s[2].u.u_ct0  (
    .a(\s[2].u.m02 ),
    .b(\s[2].u.m11 ),
    .y(\s[2].u.ct0 )
  );
  g_or \s[2].u.u_ct1  (
    .a(\s[2].u.m12 ),
    .b(\s[2].u.y2 ),
    .y(\s[2].u.ct1 )
  );
  g_or \s[2].u.u_dn  (
    .a(\s[2].u.done ),
    .b(\s[2].u.wq ),
    .y(\s[2].u.dn )
  );
  g_nor \s[2].u.u_dnb  (
    .a(\s[2].u.wm ),
    .b(\s[2].u.done ),
    .y(\s[2].u.dnb )
  );
  g_nor \s[2].u.u_done  (
    .a(\s[2].u.wq ),
    .b(\s[2].u.dnb ),
    .y(\s[2].u.done )
  );
  g_and \s[2].u.u_k0  (
    .a(\s[2].u.t0 ),
    .b(\s[2].u.q0 ),
    .y(\s[2].u.k0 )
  );
  g_or \s[2].u.u_k01  (
    .a(\s[2].u.k0 ),
    .b(\s[2].u.k1 ),
    .y(\s[2].u.k01 )
  );
  g_and \s[2].u.u_k1  (
    .a(\s[2].u.t1 ),
    .b(\s[2].u.q1 ),
    .y(\s[2].u.k1 )
  );
  g_and \s[2].u.u_k2  (
    .a(\s[2].u.t2 ),
    .b(\s[2].u.q2 ),
    .y(\s[2].u.k2 )
  );
  g_or \s[2].u.u_kc  (
    .a(\s[2].u.kc0 ),
    .b(\s[2].u.kc1 ),
    .y(\s[2].u.kc )
  );
  g_and \s[2].u.u_kc0  (
    .a(\s[1].u.ct ),
    .b(\s[2].u.mct ),
    .y(\s[2].u.kc0 )
  );
  g_and \s[2].u.u_kc1  (
    .a(\s[1].u.cf ),
    .b(\s[2].u.mcf ),
    .y(\s[2].u.kc1 )
  );
  g_or \s[2].u.u_ks  (
    .a(\s[2].u.ks0 ),
    .b(\s[2].u.ks1 ),
    .y(\s[2].u.ks )
  );
  g_and \s[2].u.u_ks0  (
    .a(\s[2].u.st ),
    .b(\s[2].u.mst ),
    .y(\s[2].u.ks0 )
  );
  g_and \s[2].u.u_ks1  (
    .a(\s[2].u.sf ),
    .b(\s[2].u.msf ),
    .y(\s[2].u.ks1 )
  );
  g_and \s[2].u.u_m00  (
    .a(\s[2].u.q0 ),
    .b(x0[2]),
    .y(\s[2].u.m00 )
  );
  g_and \s[2].u.u_m01  (
    .a(\s[2].u.q1 ),
    .b(x0[2]),
    .y(\s[2].u.m01 )
  );
  g_and \s[2].u.u_m02  (
    .a(\s[2].u.q2 ),
    .b(x0[2]),
    .y(\s[2].u.m02 )
  );
  g_and \s[2].u.u_m10  (
    .a(\s[2].u.q0 ),
    .b(x1[2]),
    .y(\s[2].u.m10 )
  );
  g_and \s[2].u.u_m11  (
    .a(\s[2].u.q1 ),
    .b(x1[2]),
    .y(\s[2].u.m11 )
  );
  g_and \s[2].u.u_m12  (
    .a(\s[2].u.q2 ),
    .b(x1[2]),
    .y(\s[2].u.m12 )
  );
  g_nor \s[2].u.u_mcf  (
    .a(\s[1].u.ct ),
    .b(\s[2].u.mct ),
    .y(\s[2].u.mcf )
  );
  g_nor \s[2].u.u_mct  (
    .a(\s[1].u.cf ),
    .b(\s[2].u.mcf ),
    .y(\s[2].u.mct )
  );
  g_nor \s[2].u.u_msf  (
    .a(\s[2].u.st ),
    .b(\s[2].u.mst ),
    .y(\s[2].u.msf )
  );
  g_nor \s[2].u.u_mst  (
    .a(\s[2].u.sf ),
    .b(\s[2].u.msf ),
    .y(\s[2].u.mst )
  );
  g_nor4 \s[2].u.u_q0  (
    .a(\s[2].u.t1 ),
    .b(\s[2].u.t2 ),
    .c(\s[2].u.q1 ),
    .d(\s[2].u.q2 ),
    .y(\s[2].u.q0 )
  );
  g_nor4 \s[2].u.u_q1  (
    .a(\s[2].u.t0 ),
    .b(\s[2].u.t2 ),
    .c(\s[2].u.q0 ),
    .d(\s[2].u.q2 ),
    .y(\s[2].u.q1 )
  );
  g_nor4 \s[2].u.u_q2  (
    .a(\s[2].u.t0 ),
    .b(\s[2].u.t1 ),
    .c(\s[2].u.q0 ),
    .d(\s[2].u.q1 ),
    .y(\s[2].u.q2 )
  );
  g_or \s[2].u.u_sf  (
    .a(\s[2].u.sf0 ),
    .b(\s[2].u.sf1 ),
    .y(\s[2].u.sf )
  );
  g_or \s[2].u.u_sf0  (
    .a(\s[2].u.m00 ),
    .b(\s[2].u.m02 ),
    .y(\s[2].u.sf0 )
  );
  g_or \s[2].u.u_sf1  (
    .a(\s[2].u.m11 ),
    .b(\s[1].u.y0 ),
    .y(\s[2].u.sf1 )
  );
  g_or \s[2].u.u_st  (
    .a(\s[2].u.st0 ),
    .b(\s[2].u.st1 ),
    .y(\s[2].u.st )
  );
  g_or \s[2].u.u_st0  (
    .a(\s[2].u.m01 ),
    .b(\s[2].u.m10 ),
    .y(\s[2].u.st0 )
  );
  g_or \s[2].u.u_st1  (
    .a(\s[2].u.m12 ),
    .b(\s[1].u.zt ),
    .y(\s[2].u.st1 )
  );
  g_and \s[2].u.u_t0  (
    .a(\s[2].u.tsf ),
    .b(\s[2].u.mcf ),
    .y(\s[2].u.t0 )
  );
  g_or \s[2].u.u_t1  (
    .a(\s[2].u.t1r ),
    .b(\s[2].u.t1b ),
    .y(\s[2].u.t1 )
  );
  g_and \s[2].u.u_t1a  (
    .a(\s[2].u.tst ),
    .b(\s[2].u.mcf ),
    .y(\s[2].u.t1a )
  );
  g_and \s[2].u.u_t1b  (
    .a(\s[2].u.tsf ),
    .b(\s[2].u.mct ),
    .y(\s[2].u.t1b )
  );
  g_or \s[2].u.u_t1r  (
    .a(\s[2].u.t1a ),
    .b(rst),
    .y(\s[2].u.t1r )
  );
  g_and \s[2].u.u_t2  (
    .a(\s[2].u.tst ),
    .b(\s[2].u.mct ),
    .y(\s[2].u.t2 )
  );
  g_nor3 \s[2].u.u_tr  (
    .a(\s[2].u.dnb ),
    .b(\s[2].u.wm ),
    .c(dbl),
    .y(\s[2].u.tr )
  );
  g_and \s[2].u.u_tsf  (
    .a(\s[2].u.msf ),
    .b(\s[2].u.tr ),
    .y(\s[2].u.tsf )
  );
  g_and \s[2].u.u_tst  (
    .a(\s[2].u.mst ),
    .b(\s[2].u.tr ),
    .y(\s[2].u.tst )
  );
  c2 \s[2].u.u_wm  (
    .a(\s[2].u.ks ),
    .b(\s[2].u.kc ),
    .q(\s[2].u.wm )
  );
  g_or \s[2].u.u_wq  (
    .a(\s[2].u.k01 ),
    .b(\s[2].u.k2 ),
    .y(\s[2].u.wq )
  );
  g_and \s[2].u.u_y0  (
    .a(\s[2].u.q0 ),
    .b(dbl),
    .y(\s[2].u.y0 )
  );
  g_and \s[2].u.u_y1  (
    .a(\s[2].u.q1 ),
    .b(dbl),
    .y(\s[2].u.y1 )
  );
  g_and \s[2].u.u_y2  (
    .a(\s[2].u.q2 ),
    .b(dbl),
    .y(\s[2].u.y2 )
  );
  g_or \s[2].u.u_zt  (
    .a(\s[2].u.y1 ),
    .b(\s[2].u.y2 ),
    .y(\s[2].u.zt )
  );
  g_or \s[3].u.u_cf  (
    .a(\s[3].u.cf0 ),
    .b(\s[3].u.cf2 ),
    .y(\s[3].u.cf )
  );
  g_or \s[3].u.u_cf0  (
    .a(\s[3].u.m00 ),
    .b(\s[3].u.m01 ),
    .y(\s[3].u.cf0 )
  );
  g_or \s[3].u.u_cf1  (
    .a(\s[3].u.y0 ),
    .b(\s[3].u.y1 ),
    .y(\s[3].u.cf1 )
  );
  g_or \s[3].u.u_cf2  (
    .a(\s[3].u.m10 ),
    .b(\s[3].u.cf1 ),
    .y(\s[3].u.cf2 )
  );
  g_or \s[3].u.u_ct  (
    .a(\s[3].u.ct0 ),
    .b(\s[3].u.ct1 ),
    .y(\s[3].u.ct )
  );
  g_or \s[3].u.u_ct0  (
    .a(\s[3].u.m02 ),
    .b(\s[3].u.m11 ),
    .y(\s[3].u.ct0 )
  );
  g_or \s[3].u.u_ct1  (
    .a(\s[3].u.m12 ),
    .b(\s[3].u.y2 ),
    .y(\s[3].u.ct1 )
  );
  g_or \s[3].u.u_dn  (
    .a(\s[3].u.done ),
    .b(\s[3].u.wq ),
    .y(\s[3].u.dn )
  );
  g_nor \s[3].u.u_dnb  (
    .a(\s[3].u.wm ),
    .b(\s[3].u.done ),
    .y(\s[3].u.dnb )
  );
  g_nor \s[3].u.u_done  (
    .a(\s[3].u.wq ),
    .b(\s[3].u.dnb ),
    .y(\s[3].u.done )
  );
  g_and \s[3].u.u_k0  (
    .a(\s[3].u.t0 ),
    .b(\s[3].u.q0 ),
    .y(\s[3].u.k0 )
  );
  g_or \s[3].u.u_k01  (
    .a(\s[3].u.k0 ),
    .b(\s[3].u.k1 ),
    .y(\s[3].u.k01 )
  );
  g_and \s[3].u.u_k1  (
    .a(\s[3].u.t1 ),
    .b(\s[3].u.q1 ),
    .y(\s[3].u.k1 )
  );
  g_and \s[3].u.u_k2  (
    .a(\s[3].u.t2 ),
    .b(\s[3].u.q2 ),
    .y(\s[3].u.k2 )
  );
  g_or \s[3].u.u_kc  (
    .a(\s[3].u.kc0 ),
    .b(\s[3].u.kc1 ),
    .y(\s[3].u.kc )
  );
  g_and \s[3].u.u_kc0  (
    .a(\s[2].u.ct ),
    .b(\s[3].u.mct ),
    .y(\s[3].u.kc0 )
  );
  g_and \s[3].u.u_kc1  (
    .a(\s[2].u.cf ),
    .b(\s[3].u.mcf ),
    .y(\s[3].u.kc1 )
  );
  g_or \s[3].u.u_ks  (
    .a(\s[3].u.ks0 ),
    .b(\s[3].u.ks1 ),
    .y(\s[3].u.ks )
  );
  g_and \s[3].u.u_ks0  (
    .a(\s[3].u.st ),
    .b(\s[3].u.mst ),
    .y(\s[3].u.ks0 )
  );
  g_and \s[3].u.u_ks1  (
    .a(\s[3].u.sf ),
    .b(\s[3].u.msf ),
    .y(\s[3].u.ks1 )
  );
  g_and \s[3].u.u_m00  (
    .a(\s[3].u.q0 ),
    .b(x0[3]),
    .y(\s[3].u.m00 )
  );
  g_and \s[3].u.u_m01  (
    .a(\s[3].u.q1 ),
    .b(x0[3]),
    .y(\s[3].u.m01 )
  );
  g_and \s[3].u.u_m02  (
    .a(\s[3].u.q2 ),
    .b(x0[3]),
    .y(\s[3].u.m02 )
  );
  g_and \s[3].u.u_m10  (
    .a(\s[3].u.q0 ),
    .b(x1[3]),
    .y(\s[3].u.m10 )
  );
  g_and \s[3].u.u_m11  (
    .a(\s[3].u.q1 ),
    .b(x1[3]),
    .y(\s[3].u.m11 )
  );
  g_and \s[3].u.u_m12  (
    .a(\s[3].u.q2 ),
    .b(x1[3]),
    .y(\s[3].u.m12 )
  );
  g_nor \s[3].u.u_mcf  (
    .a(\s[2].u.ct ),
    .b(\s[3].u.mct ),
    .y(\s[3].u.mcf )
  );
  g_nor \s[3].u.u_mct  (
    .a(\s[2].u.cf ),
    .b(\s[3].u.mcf ),
    .y(\s[3].u.mct )
  );
  g_nor \s[3].u.u_msf  (
    .a(\s[3].u.st ),
    .b(\s[3].u.mst ),
    .y(\s[3].u.msf )
  );
  g_nor \s[3].u.u_mst  (
    .a(\s[3].u.sf ),
    .b(\s[3].u.msf ),
    .y(\s[3].u.mst )
  );
  g_nor4 \s[3].u.u_q0  (
    .a(\s[3].u.t1 ),
    .b(\s[3].u.t2 ),
    .c(\s[3].u.q1 ),
    .d(\s[3].u.q2 ),
    .y(\s[3].u.q0 )
  );
  g_nor4 \s[3].u.u_q1  (
    .a(\s[3].u.t0 ),
    .b(\s[3].u.t2 ),
    .c(\s[3].u.q0 ),
    .d(\s[3].u.q2 ),
    .y(\s[3].u.q1 )
  );
  g_nor4 \s[3].u.u_q2  (
    .a(\s[3].u.t0 ),
    .b(\s[3].u.t1 ),
    .c(\s[3].u.q0 ),
    .d(\s[3].u.q1 ),
    .y(\s[3].u.q2 )
  );
  g_or \s[3].u.u_sf  (
    .a(\s[3].u.sf0 ),
    .b(\s[3].u.sf1 ),
    .y(\s[3].u.sf )
  );
  g_or \s[3].u.u_sf0  (
    .a(\s[3].u.m00 ),
    .b(\s[3].u.m02 ),
    .y(\s[3].u.sf0 )
  );
  g_or \s[3].u.u_sf1  (
    .a(\s[3].u.m11 ),
    .b(\s[2].u.y0 ),
    .y(\s[3].u.sf1 )
  );
  g_or \s[3].u.u_st  (
    .a(\s[3].u.st0 ),
    .b(\s[3].u.st1 ),
    .y(\s[3].u.st )
  );
  g_or \s[3].u.u_st0  (
    .a(\s[3].u.m01 ),
    .b(\s[3].u.m10 ),
    .y(\s[3].u.st0 )
  );
  g_or \s[3].u.u_st1  (
    .a(\s[3].u.m12 ),
    .b(\s[2].u.zt ),
    .y(\s[3].u.st1 )
  );
  g_and \s[3].u.u_t0  (
    .a(\s[3].u.tsf ),
    .b(\s[3].u.mcf ),
    .y(\s[3].u.t0 )
  );
  g_or \s[3].u.u_t1  (
    .a(\s[3].u.t1r ),
    .b(\s[3].u.t1b ),
    .y(\s[3].u.t1 )
  );
  g_and \s[3].u.u_t1a  (
    .a(\s[3].u.tst ),
    .b(\s[3].u.mcf ),
    .y(\s[3].u.t1a )
  );
  g_and \s[3].u.u_t1b  (
    .a(\s[3].u.tsf ),
    .b(\s[3].u.mct ),
    .y(\s[3].u.t1b )
  );
  g_or \s[3].u.u_t1r  (
    .a(\s[3].u.t1a ),
    .b(rst),
    .y(\s[3].u.t1r )
  );
  g_and \s[3].u.u_t2  (
    .a(\s[3].u.tst ),
    .b(\s[3].u.mct ),
    .y(\s[3].u.t2 )
  );
  g_nor3 \s[3].u.u_tr  (
    .a(\s[3].u.dnb ),
    .b(\s[3].u.wm ),
    .c(dbl),
    .y(\s[3].u.tr )
  );
  g_and \s[3].u.u_tsf  (
    .a(\s[3].u.msf ),
    .b(\s[3].u.tr ),
    .y(\s[3].u.tsf )
  );
  g_and \s[3].u.u_tst  (
    .a(\s[3].u.mst ),
    .b(\s[3].u.tr ),
    .y(\s[3].u.tst )
  );
  c2 \s[3].u.u_wm  (
    .a(\s[3].u.ks ),
    .b(\s[3].u.kc ),
    .q(\s[3].u.wm )
  );
  g_or \s[3].u.u_wq  (
    .a(\s[3].u.k01 ),
    .b(\s[3].u.k2 ),
    .y(\s[3].u.wq )
  );
  g_and \s[3].u.u_y0  (
    .a(\s[3].u.q0 ),
    .b(dbl),
    .y(\s[3].u.y0 )
  );
  g_and \s[3].u.u_y1  (
    .a(\s[3].u.q1 ),
    .b(dbl),
    .y(\s[3].u.y1 )
  );
  g_and \s[3].u.u_y2  (
    .a(\s[3].u.q2 ),
    .b(dbl),
    .y(\s[3].u.y2 )
  );
  g_or \s[3].u.u_zt  (
    .a(\s[3].u.y1 ),
    .b(\s[3].u.y2 ),
    .y(\s[3].u.zt )
  );
  g_or \s[4].u.u_cf  (
    .a(\s[4].u.cf0 ),
    .b(\s[4].u.cf2 ),
    .y(\s[0].u.cif )
  );
  g_or \s[4].u.u_cf0  (
    .a(\s[4].u.m00 ),
    .b(\s[4].u.m01 ),
    .y(\s[4].u.cf0 )
  );
  g_or \s[4].u.u_cf1  (
    .a(\s[0].u.zif ),
    .b(\s[4].u.y1 ),
    .y(\s[4].u.cf1 )
  );
  g_or \s[4].u.u_cf2  (
    .a(\s[4].u.m10 ),
    .b(\s[4].u.cf1 ),
    .y(\s[4].u.cf2 )
  );
  g_or \s[4].u.u_ct  (
    .a(\s[4].u.ct0 ),
    .b(\s[4].u.ct1 ),
    .y(\s[0].u.cit )
  );
  g_or \s[4].u.u_ct0  (
    .a(\s[4].u.m02 ),
    .b(\s[4].u.m11 ),
    .y(\s[4].u.ct0 )
  );
  g_or \s[4].u.u_ct1  (
    .a(\s[4].u.m12 ),
    .b(\s[4].u.y2 ),
    .y(\s[4].u.ct1 )
  );
  g_or \s[4].u.u_dn  (
    .a(\s[4].u.done ),
    .b(\s[4].u.wq ),
    .y(\s[4].u.dn )
  );
  g_nor \s[4].u.u_dnb  (
    .a(\s[4].u.wm ),
    .b(\s[4].u.done ),
    .y(\s[4].u.dnb )
  );
  g_nor \s[4].u.u_done  (
    .a(\s[4].u.wq ),
    .b(\s[4].u.dnb ),
    .y(\s[4].u.done )
  );
  g_and \s[4].u.u_k0  (
    .a(\s[4].u.t0 ),
    .b(\s[4].u.q0 ),
    .y(\s[4].u.k0 )
  );
  g_or \s[4].u.u_k01  (
    .a(\s[4].u.k0 ),
    .b(\s[4].u.k1 ),
    .y(\s[4].u.k01 )
  );
  g_and \s[4].u.u_k1  (
    .a(\s[4].u.t1 ),
    .b(\s[4].u.q1 ),
    .y(\s[4].u.k1 )
  );
  g_and \s[4].u.u_k2  (
    .a(\s[4].u.t2 ),
    .b(\s[4].u.q2 ),
    .y(\s[4].u.k2 )
  );
  g_or \s[4].u.u_kc  (
    .a(\s[4].u.kc0 ),
    .b(\s[4].u.kc1 ),
    .y(\s[4].u.kc )
  );
  g_and \s[4].u.u_kc0  (
    .a(\s[3].u.ct ),
    .b(\s[4].u.mct ),
    .y(\s[4].u.kc0 )
  );
  g_and \s[4].u.u_kc1  (
    .a(\s[3].u.cf ),
    .b(\s[4].u.mcf ),
    .y(\s[4].u.kc1 )
  );
  g_or \s[4].u.u_ks  (
    .a(\s[4].u.ks0 ),
    .b(\s[4].u.ks1 ),
    .y(\s[4].u.ks )
  );
  g_and \s[4].u.u_ks0  (
    .a(\s[4].u.st ),
    .b(\s[4].u.mst ),
    .y(\s[4].u.ks0 )
  );
  g_and \s[4].u.u_ks1  (
    .a(\s[4].u.sf ),
    .b(\s[4].u.msf ),
    .y(\s[4].u.ks1 )
  );
  g_and \s[4].u.u_m00  (
    .a(\s[4].u.q0 ),
    .b(x0[4]),
    .y(\s[4].u.m00 )
  );
  g_and \s[4].u.u_m01  (
    .a(\s[4].u.q1 ),
    .b(x0[4]),
    .y(\s[4].u.m01 )
  );
  g_and \s[4].u.u_m02  (
    .a(\s[4].u.q2 ),
    .b(x0[4]),
    .y(\s[4].u.m02 )
  );
  g_and \s[4].u.u_m10  (
    .a(\s[4].u.q0 ),
    .b(x1[4]),
    .y(\s[4].u.m10 )
  );
  g_and \s[4].u.u_m11  (
    .a(\s[4].u.q1 ),
    .b(x1[4]),
    .y(\s[4].u.m11 )
  );
  g_and \s[4].u.u_m12  (
    .a(\s[4].u.q2 ),
    .b(x1[4]),
    .y(\s[4].u.m12 )
  );
  g_nor \s[4].u.u_mcf  (
    .a(\s[3].u.ct ),
    .b(\s[4].u.mct ),
    .y(\s[4].u.mcf )
  );
  g_nor \s[4].u.u_mct  (
    .a(\s[3].u.cf ),
    .b(\s[4].u.mcf ),
    .y(\s[4].u.mct )
  );
  g_nor \s[4].u.u_msf  (
    .a(\s[4].u.st ),
    .b(\s[4].u.mst ),
    .y(\s[4].u.msf )
  );
  g_nor \s[4].u.u_mst  (
    .a(\s[4].u.sf ),
    .b(\s[4].u.msf ),
    .y(\s[4].u.mst )
  );
  g_nor4 \s[4].u.u_q0  (
    .a(\s[4].u.t1 ),
    .b(\s[4].u.t2 ),
    .c(\s[4].u.q1 ),
    .d(\s[4].u.q2 ),
    .y(\s[4].u.q0 )
  );
  g_nor4 \s[4].u.u_q1  (
    .a(\s[4].u.t0 ),
    .b(\s[4].u.t2 ),
    .c(\s[4].u.q0 ),
    .d(\s[4].u.q2 ),
    .y(\s[4].u.q1 )
  );
  g_nor4 \s[4].u.u_q2  (
    .a(\s[4].u.t0 ),
    .b(\s[4].u.t1 ),
    .c(\s[4].u.q0 ),
    .d(\s[4].u.q1 ),
    .y(\s[4].u.q2 )
  );
  g_or \s[4].u.u_sf  (
    .a(\s[4].u.sf0 ),
    .b(\s[4].u.sf1 ),
    .y(\s[4].u.sf )
  );
  g_or \s[4].u.u_sf0  (
    .a(\s[4].u.m00 ),
    .b(\s[4].u.m02 ),
    .y(\s[4].u.sf0 )
  );
  g_or \s[4].u.u_sf1  (
    .a(\s[4].u.m11 ),
    .b(\s[3].u.y0 ),
    .y(\s[4].u.sf1 )
  );
  g_or \s[4].u.u_st  (
    .a(\s[4].u.st0 ),
    .b(\s[4].u.st1 ),
    .y(\s[4].u.st )
  );
  g_or \s[4].u.u_st0  (
    .a(\s[4].u.m01 ),
    .b(\s[4].u.m10 ),
    .y(\s[4].u.st0 )
  );
  g_or \s[4].u.u_st1  (
    .a(\s[4].u.m12 ),
    .b(\s[3].u.zt ),
    .y(\s[4].u.st1 )
  );
  g_and \s[4].u.u_t0  (
    .a(\s[4].u.tsf ),
    .b(\s[4].u.mcf ),
    .y(\s[4].u.t0 )
  );
  g_or \s[4].u.u_t1  (
    .a(\s[4].u.t1r ),
    .b(\s[4].u.t1b ),
    .y(\s[4].u.t1 )
  );
  g_and \s[4].u.u_t1a  (
    .a(\s[4].u.tst ),
    .b(\s[4].u.mcf ),
    .y(\s[4].u.t1a )
  );
  g_and \s[4].u.u_t1b  (
    .a(\s[4].u.tsf ),
    .b(\s[4].u.mct ),
    .y(\s[4].u.t1b )
  );
  g_or \s[4].u.u_t1r  (
    .a(\s[4].u.t1a ),
    .b(rst),
    .y(\s[4].u.t1r )
  );
  g_and \s[4].u.u_t2  (
    .a(\s[4].u.tst ),
    .b(\s[4].u.mct ),
    .y(\s[4].u.t2 )
  );
  g_nor3 \s[4].u.u_tr  (
    .a(\s[4].u.dnb ),
    .b(\s[4].u.wm ),
    .c(dbl),
    .y(\s[4].u.tr )
  );
  g_and \s[4].u.u_tsf  (
    .a(\s[4].u.msf ),
    .b(\s[4].u.tr ),
    .y(\s[4].u.tsf )
  );
  g_and \s[4].u.u_tst  (
    .a(\s[4].u.mst ),
    .b(\s[4].u.tr ),
    .y(\s[4].u.tst )
  );
  c2 \s[4].u.u_wm  (
    .a(\s[4].u.ks ),
    .b(\s[4].u.kc ),
    .q(\s[4].u.wm )
  );
  g_or \s[4].u.u_wq  (
    .a(\s[4].u.k01 ),
    .b(\s[4].u.k2 ),
    .y(\s[4].u.wq )
  );
  g_and \s[4].u.u_y0  (
    .a(\s[4].u.q0 ),
    .b(dbl),
    .y(\s[0].u.zif )
  );
  g_and \s[4].u.u_y1  (
    .a(\s[4].u.q1 ),
    .b(dbl),
    .y(\s[4].u.y1 )
  );
  g_and \s[4].u.u_y2  (
    .a(\s[4].u.q2 ),
    .b(dbl),
    .y(\s[4].u.y2 )
  );
  g_or \s[4].u.u_zt  (
    .a(\s[4].u.y1 ),
    .b(\s[4].u.y2 ),
    .y(\s[0].u.zit )
  );
  c2 \u_tree.n[1].u  (
    .a(\u_tree.h [2]),
    .b(\u_tree.h [3]),
    .q(\u_tree.y )
  );
  c2 \u_tree.n[2].u  (
    .a(\u_tree.h [4]),
    .b(\s[0].u.dn ),
    .q(\u_tree.h [2])
  );
  c2 \u_tree.n[3].u  (
    .a(\s[1].u.dn ),
    .b(\s[2].u.dn ),
    .q(\u_tree.h [3])
  );
  c2 \u_tree.n[4].u  (
    .a(\s[3].u.dn ),
    .b(\s[4].u.dn ),
    .q(\u_tree.h [4])
  );
  assign \s[4].u.rst  = rst;
  assign \s[4].u.x0  = x0[4];
  assign \s[4].u.x1  = x1[4];
  assign \s[4].u.xd  = dbl;
  assign \s[4].u.cit  = \s[3].u.ct ;
  assign \s[4].u.cif  = \s[3].u.cf ;
  assign \s[4].u.zit  = \s[3].u.zt ;
  assign \s[4].u.zif  = \s[3].u.y0 ;
  assign \s[4].u.ct  = \s[0].u.cit ;
  assign \s[4].u.cf  = \s[0].u.cif ;
  assign \s[4].u.zt  = \s[0].u.zit ;
  assign \s[4].u.y0  = \s[0].u.zif ;
  assign \s[3].u.rst  = rst;
  assign \s[3].u.x0  = x0[3];
  assign \s[3].u.x1  = x1[3];
  assign \s[3].u.xd  = dbl;
  assign \s[3].u.cit  = \s[2].u.ct ;
  assign \s[3].u.cif  = \s[2].u.cf ;
  assign \s[3].u.zit  = \s[2].u.zt ;
  assign \s[3].u.zif  = \s[2].u.y0 ;
  assign \s[2].u.rst  = rst;
  assign \s[2].u.x0  = x0[2];
  assign \s[2].u.x1  = x1[2];
  assign \s[2].u.xd  = dbl;
  assign \s[2].u.cit  = \s[1].u.ct ;
  assign \s[2].u.cif  = \s[1].u.cf ;
  assign \s[2].u.zit  = \s[1].u.zt ;
  assign \s[2].u.zif  = \s[1].u.y0 ;
  assign \s[1].u.rst  = rst;
  assign \s[1].u.x0  = x0[1];
  assign \s[1].u.x1  = x1[1];
  assign \s[1].u.xd  = dbl;
  assign \s[1].u.cit  = \s[0].u.ct ;
  assign \s[1].u.cif  = \s[0].u.cf ;
  assign \s[1].u.zit  = \s[0].u.zt ;
  assign \s[1].u.zif  = \s[0].u.y0 ;
  assign \s[0].u.rst  = rst;
  assign \s[0].u.x0  = x0[0];
  assign \s[0].u.x1  = x1[0];
  assign \s[0].u.xd  = dbl;
  assign \u_tree.d  = { \s[4].u.dn , \s[3].u.dn , \s[2].u.dn , \s[1].u.dn , \s[0].u.dn  };
  assign \u_tree.h [1] = \u_tree.y ;
  assign \u_tree.h [9:5] = { \s[4].u.dn , \s[3].u.dn , \s[2].u.dn , \s[1].u.dn , \s[0].u.dn  };
  assign dn = { \s[4].u.dn , \s[3].u.dn , \s[2].u.dn , \s[1].u.dn , \s[0].u.dn  };
  assign y2 = { \s[4].u.y2 , \s[3].u.y2 , \s[2].u.y2 , \s[1].u.y2 , \s[0].u.y2  };
  assign y1 = { \s[4].u.y1 , \s[3].u.y1 , \s[2].u.y1 , \s[1].u.y1 , \s[0].u.y1  };
  assign y0 = { \s[0].u.zif , \s[3].u.y0 , \s[2].u.y0 , \s[1].u.y0 , \s[0].u.y0  };
  assign zt = { \s[0].u.zit , \s[3].u.zt , \s[2].u.zt , \s[1].u.zt , \s[0].u.zt  };
  assign cf = { \s[0].u.cif , \s[3].u.cf , \s[2].u.cf , \s[1].u.cf , \s[0].u.cf  };
  assign ct = { \s[0].u.cit , \s[3].u.ct , \s[2].u.ct , \s[1].u.ct , \s[0].u.ct  };
  assign r2 = \s[4].u.y2 ;
  assign r1 = \s[4].u.y1 ;
  assign r0 = \s[0].u.zif ;
  assign ack = \u_tree.y ;
endmodule
