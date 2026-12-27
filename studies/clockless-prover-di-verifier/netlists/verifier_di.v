
module verifier_di(rst, x0, x1, dbl, ack, r0, r1, r2);
  input rst;
  wire rst;
  input [30:0] x0;
  wire [30:0] x0;
  input [30:0] x1;
  wire [30:0] x1;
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
  wire [30:0] cf;
  wire [30:0] ct;
  wire [30:0] dn;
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
  wire \s[10].u.cf ;
  wire \s[10].u.cf0 ;
  wire \s[10].u.cf1 ;
  wire \s[10].u.cf2 ;
  wire \s[10].u.cif ;
  wire \s[10].u.cit ;
  wire \s[10].u.ct ;
  wire \s[10].u.ct0 ;
  wire \s[10].u.ct1 ;
  wire \s[10].u.dn ;
  wire \s[10].u.dnb ;
  wire \s[10].u.done ;
  wire \s[10].u.k0 ;
  wire \s[10].u.k01 ;
  wire \s[10].u.k1 ;
  wire \s[10].u.k2 ;
  wire \s[10].u.kc ;
  wire \s[10].u.kc0 ;
  wire \s[10].u.kc1 ;
  wire \s[10].u.ks ;
  wire \s[10].u.ks0 ;
  wire \s[10].u.ks1 ;
  wire \s[10].u.m00 ;
  wire \s[10].u.m01 ;
  wire \s[10].u.m02 ;
  wire \s[10].u.m10 ;
  wire \s[10].u.m11 ;
  wire \s[10].u.m12 ;
  wire \s[10].u.mcf ;
  wire \s[10].u.mct ;
  wire \s[10].u.msf ;
  wire \s[10].u.mst ;
  wire \s[10].u.q0 ;
  wire \s[10].u.q1 ;
  wire \s[10].u.q2 ;
  wire \s[10].u.rst ;
  wire \s[10].u.sf ;
  wire \s[10].u.sf0 ;
  wire \s[10].u.sf1 ;
  wire \s[10].u.st ;
  wire \s[10].u.st0 ;
  wire \s[10].u.st1 ;
  wire \s[10].u.t0 ;
  wire \s[10].u.t1 ;
  wire \s[10].u.t1a ;
  wire \s[10].u.t1b ;
  wire \s[10].u.t1r ;
  wire \s[10].u.t2 ;
  wire \s[10].u.tr ;
  wire \s[10].u.tsf ;
  wire \s[10].u.tst ;
  wire \s[10].u.wm ;
  wire \s[10].u.wq ;
  wire \s[10].u.x0 ;
  wire \s[10].u.x1 ;
  wire \s[10].u.xd ;
  wire \s[10].u.y0 ;
  wire \s[10].u.y1 ;
  wire \s[10].u.y2 ;
  wire \s[10].u.zif ;
  wire \s[10].u.zit ;
  wire \s[10].u.zt ;
  wire \s[11].u.cf ;
  wire \s[11].u.cf0 ;
  wire \s[11].u.cf1 ;
  wire \s[11].u.cf2 ;
  wire \s[11].u.cif ;
  wire \s[11].u.cit ;
  wire \s[11].u.ct ;
  wire \s[11].u.ct0 ;
  wire \s[11].u.ct1 ;
  wire \s[11].u.dn ;
  wire \s[11].u.dnb ;
  wire \s[11].u.done ;
  wire \s[11].u.k0 ;
  wire \s[11].u.k01 ;
  wire \s[11].u.k1 ;
  wire \s[11].u.k2 ;
  wire \s[11].u.kc ;
  wire \s[11].u.kc0 ;
  wire \s[11].u.kc1 ;
  wire \s[11].u.ks ;
  wire \s[11].u.ks0 ;
  wire \s[11].u.ks1 ;
  wire \s[11].u.m00 ;
  wire \s[11].u.m01 ;
  wire \s[11].u.m02 ;
  wire \s[11].u.m10 ;
  wire \s[11].u.m11 ;
  wire \s[11].u.m12 ;
  wire \s[11].u.mcf ;
  wire \s[11].u.mct ;
  wire \s[11].u.msf ;
  wire \s[11].u.mst ;
  wire \s[11].u.q0 ;
  wire \s[11].u.q1 ;
  wire \s[11].u.q2 ;
  wire \s[11].u.rst ;
  wire \s[11].u.sf ;
  wire \s[11].u.sf0 ;
  wire \s[11].u.sf1 ;
  wire \s[11].u.st ;
  wire \s[11].u.st0 ;
  wire \s[11].u.st1 ;
  wire \s[11].u.t0 ;
  wire \s[11].u.t1 ;
  wire \s[11].u.t1a ;
  wire \s[11].u.t1b ;
  wire \s[11].u.t1r ;
  wire \s[11].u.t2 ;
  wire \s[11].u.tr ;
  wire \s[11].u.tsf ;
  wire \s[11].u.tst ;
  wire \s[11].u.wm ;
  wire \s[11].u.wq ;
  wire \s[11].u.x0 ;
  wire \s[11].u.x1 ;
  wire \s[11].u.xd ;
  wire \s[11].u.y0 ;
  wire \s[11].u.y1 ;
  wire \s[11].u.y2 ;
  wire \s[11].u.zif ;
  wire \s[11].u.zit ;
  wire \s[11].u.zt ;
  wire \s[12].u.cf ;
  wire \s[12].u.cf0 ;
  wire \s[12].u.cf1 ;
  wire \s[12].u.cf2 ;
  wire \s[12].u.cif ;
  wire \s[12].u.cit ;
  wire \s[12].u.ct ;
  wire \s[12].u.ct0 ;
  wire \s[12].u.ct1 ;
  wire \s[12].u.dn ;
  wire \s[12].u.dnb ;
  wire \s[12].u.done ;
  wire \s[12].u.k0 ;
  wire \s[12].u.k01 ;
  wire \s[12].u.k1 ;
  wire \s[12].u.k2 ;
  wire \s[12].u.kc ;
  wire \s[12].u.kc0 ;
  wire \s[12].u.kc1 ;
  wire \s[12].u.ks ;
  wire \s[12].u.ks0 ;
  wire \s[12].u.ks1 ;
  wire \s[12].u.m00 ;
  wire \s[12].u.m01 ;
  wire \s[12].u.m02 ;
  wire \s[12].u.m10 ;
  wire \s[12].u.m11 ;
  wire \s[12].u.m12 ;
  wire \s[12].u.mcf ;
  wire \s[12].u.mct ;
  wire \s[12].u.msf ;
  wire \s[12].u.mst ;
  wire \s[12].u.q0 ;
  wire \s[12].u.q1 ;
  wire \s[12].u.q2 ;
  wire \s[12].u.rst ;
  wire \s[12].u.sf ;
  wire \s[12].u.sf0 ;
  wire \s[12].u.sf1 ;
  wire \s[12].u.st ;
  wire \s[12].u.st0 ;
  wire \s[12].u.st1 ;
  wire \s[12].u.t0 ;
  wire \s[12].u.t1 ;
  wire \s[12].u.t1a ;
  wire \s[12].u.t1b ;
  wire \s[12].u.t1r ;
  wire \s[12].u.t2 ;
  wire \s[12].u.tr ;
  wire \s[12].u.tsf ;
  wire \s[12].u.tst ;
  wire \s[12].u.wm ;
  wire \s[12].u.wq ;
  wire \s[12].u.x0 ;
  wire \s[12].u.x1 ;
  wire \s[12].u.xd ;
  wire \s[12].u.y0 ;
  wire \s[12].u.y1 ;
  wire \s[12].u.y2 ;
  wire \s[12].u.zif ;
  wire \s[12].u.zit ;
  wire \s[12].u.zt ;
  wire \s[13].u.cf ;
  wire \s[13].u.cf0 ;
  wire \s[13].u.cf1 ;
  wire \s[13].u.cf2 ;
  wire \s[13].u.cif ;
  wire \s[13].u.cit ;
  wire \s[13].u.ct ;
  wire \s[13].u.ct0 ;
  wire \s[13].u.ct1 ;
  wire \s[13].u.dn ;
  wire \s[13].u.dnb ;
  wire \s[13].u.done ;
  wire \s[13].u.k0 ;
  wire \s[13].u.k01 ;
  wire \s[13].u.k1 ;
  wire \s[13].u.k2 ;
  wire \s[13].u.kc ;
  wire \s[13].u.kc0 ;
  wire \s[13].u.kc1 ;
  wire \s[13].u.ks ;
  wire \s[13].u.ks0 ;
  wire \s[13].u.ks1 ;
  wire \s[13].u.m00 ;
  wire \s[13].u.m01 ;
  wire \s[13].u.m02 ;
  wire \s[13].u.m10 ;
  wire \s[13].u.m11 ;
  wire \s[13].u.m12 ;
  wire \s[13].u.mcf ;
  wire \s[13].u.mct ;
  wire \s[13].u.msf ;
  wire \s[13].u.mst ;
  wire \s[13].u.q0 ;
  wire \s[13].u.q1 ;
  wire \s[13].u.q2 ;
  wire \s[13].u.rst ;
  wire \s[13].u.sf ;
  wire \s[13].u.sf0 ;
  wire \s[13].u.sf1 ;
  wire \s[13].u.st ;
  wire \s[13].u.st0 ;
  wire \s[13].u.st1 ;
  wire \s[13].u.t0 ;
  wire \s[13].u.t1 ;
  wire \s[13].u.t1a ;
  wire \s[13].u.t1b ;
  wire \s[13].u.t1r ;
  wire \s[13].u.t2 ;
  wire \s[13].u.tr ;
  wire \s[13].u.tsf ;
  wire \s[13].u.tst ;
  wire \s[13].u.wm ;
  wire \s[13].u.wq ;
  wire \s[13].u.x0 ;
  wire \s[13].u.x1 ;
  wire \s[13].u.xd ;
  wire \s[13].u.y0 ;
  wire \s[13].u.y1 ;
  wire \s[13].u.y2 ;
  wire \s[13].u.zif ;
  wire \s[13].u.zit ;
  wire \s[13].u.zt ;
  wire \s[14].u.cf ;
  wire \s[14].u.cf0 ;
  wire \s[14].u.cf1 ;
  wire \s[14].u.cf2 ;
  wire \s[14].u.cif ;
  wire \s[14].u.cit ;
  wire \s[14].u.ct ;
  wire \s[14].u.ct0 ;
  wire \s[14].u.ct1 ;
  wire \s[14].u.dn ;
  wire \s[14].u.dnb ;
  wire \s[14].u.done ;
  wire \s[14].u.k0 ;
  wire \s[14].u.k01 ;
  wire \s[14].u.k1 ;
  wire \s[14].u.k2 ;
  wire \s[14].u.kc ;
  wire \s[14].u.kc0 ;
  wire \s[14].u.kc1 ;
  wire \s[14].u.ks ;
  wire \s[14].u.ks0 ;
  wire \s[14].u.ks1 ;
  wire \s[14].u.m00 ;
  wire \s[14].u.m01 ;
  wire \s[14].u.m02 ;
  wire \s[14].u.m10 ;
  wire \s[14].u.m11 ;
  wire \s[14].u.m12 ;
  wire \s[14].u.mcf ;
  wire \s[14].u.mct ;
  wire \s[14].u.msf ;
  wire \s[14].u.mst ;
  wire \s[14].u.q0 ;
  wire \s[14].u.q1 ;
  wire \s[14].u.q2 ;
  wire \s[14].u.rst ;
  wire \s[14].u.sf ;
  wire \s[14].u.sf0 ;
  wire \s[14].u.sf1 ;
  wire \s[14].u.st ;
  wire \s[14].u.st0 ;
  wire \s[14].u.st1 ;
  wire \s[14].u.t0 ;
  wire \s[14].u.t1 ;
  wire \s[14].u.t1a ;
  wire \s[14].u.t1b ;
  wire \s[14].u.t1r ;
  wire \s[14].u.t2 ;
  wire \s[14].u.tr ;
  wire \s[14].u.tsf ;
  wire \s[14].u.tst ;
  wire \s[14].u.wm ;
  wire \s[14].u.wq ;
  wire \s[14].u.x0 ;
  wire \s[14].u.x1 ;
  wire \s[14].u.xd ;
  wire \s[14].u.y0 ;
  wire \s[14].u.y1 ;
  wire \s[14].u.y2 ;
  wire \s[14].u.zif ;
  wire \s[14].u.zit ;
  wire \s[14].u.zt ;
  wire \s[15].u.cf ;
  wire \s[15].u.cf0 ;
  wire \s[15].u.cf1 ;
  wire \s[15].u.cf2 ;
  wire \s[15].u.cif ;
  wire \s[15].u.cit ;
  wire \s[15].u.ct ;
  wire \s[15].u.ct0 ;
  wire \s[15].u.ct1 ;
  wire \s[15].u.dn ;
  wire \s[15].u.dnb ;
  wire \s[15].u.done ;
  wire \s[15].u.k0 ;
  wire \s[15].u.k01 ;
  wire \s[15].u.k1 ;
  wire \s[15].u.k2 ;
  wire \s[15].u.kc ;
  wire \s[15].u.kc0 ;
  wire \s[15].u.kc1 ;
  wire \s[15].u.ks ;
  wire \s[15].u.ks0 ;
  wire \s[15].u.ks1 ;
  wire \s[15].u.m00 ;
  wire \s[15].u.m01 ;
  wire \s[15].u.m02 ;
  wire \s[15].u.m10 ;
  wire \s[15].u.m11 ;
  wire \s[15].u.m12 ;
  wire \s[15].u.mcf ;
  wire \s[15].u.mct ;
  wire \s[15].u.msf ;
  wire \s[15].u.mst ;
  wire \s[15].u.q0 ;
  wire \s[15].u.q1 ;
  wire \s[15].u.q2 ;
  wire \s[15].u.rst ;
  wire \s[15].u.sf ;
  wire \s[15].u.sf0 ;
  wire \s[15].u.sf1 ;
  wire \s[15].u.st ;
  wire \s[15].u.st0 ;
  wire \s[15].u.st1 ;
  wire \s[15].u.t0 ;
  wire \s[15].u.t1 ;
  wire \s[15].u.t1a ;
  wire \s[15].u.t1b ;
  wire \s[15].u.t1r ;
  wire \s[15].u.t2 ;
  wire \s[15].u.tr ;
  wire \s[15].u.tsf ;
  wire \s[15].u.tst ;
  wire \s[15].u.wm ;
  wire \s[15].u.wq ;
  wire \s[15].u.x0 ;
  wire \s[15].u.x1 ;
  wire \s[15].u.xd ;
  wire \s[15].u.y0 ;
  wire \s[15].u.y1 ;
  wire \s[15].u.y2 ;
  wire \s[15].u.zif ;
  wire \s[15].u.zit ;
  wire \s[15].u.zt ;
  wire \s[16].u.cf ;
  wire \s[16].u.cf0 ;
  wire \s[16].u.cf1 ;
  wire \s[16].u.cf2 ;
  wire \s[16].u.cif ;
  wire \s[16].u.cit ;
  wire \s[16].u.ct ;
  wire \s[16].u.ct0 ;
  wire \s[16].u.ct1 ;
  wire \s[16].u.dn ;
  wire \s[16].u.dnb ;
  wire \s[16].u.done ;
  wire \s[16].u.k0 ;
  wire \s[16].u.k01 ;
  wire \s[16].u.k1 ;
  wire \s[16].u.k2 ;
  wire \s[16].u.kc ;
  wire \s[16].u.kc0 ;
  wire \s[16].u.kc1 ;
  wire \s[16].u.ks ;
  wire \s[16].u.ks0 ;
  wire \s[16].u.ks1 ;
  wire \s[16].u.m00 ;
  wire \s[16].u.m01 ;
  wire \s[16].u.m02 ;
  wire \s[16].u.m10 ;
  wire \s[16].u.m11 ;
  wire \s[16].u.m12 ;
  wire \s[16].u.mcf ;
  wire \s[16].u.mct ;
  wire \s[16].u.msf ;
  wire \s[16].u.mst ;
  wire \s[16].u.q0 ;
  wire \s[16].u.q1 ;
  wire \s[16].u.q2 ;
  wire \s[16].u.rst ;
  wire \s[16].u.sf ;
  wire \s[16].u.sf0 ;
  wire \s[16].u.sf1 ;
  wire \s[16].u.st ;
  wire \s[16].u.st0 ;
  wire \s[16].u.st1 ;
  wire \s[16].u.t0 ;
  wire \s[16].u.t1 ;
  wire \s[16].u.t1a ;
  wire \s[16].u.t1b ;
  wire \s[16].u.t1r ;
  wire \s[16].u.t2 ;
  wire \s[16].u.tr ;
  wire \s[16].u.tsf ;
  wire \s[16].u.tst ;
  wire \s[16].u.wm ;
  wire \s[16].u.wq ;
  wire \s[16].u.x0 ;
  wire \s[16].u.x1 ;
  wire \s[16].u.xd ;
  wire \s[16].u.y0 ;
  wire \s[16].u.y1 ;
  wire \s[16].u.y2 ;
  wire \s[16].u.zif ;
  wire \s[16].u.zit ;
  wire \s[16].u.zt ;
  wire \s[17].u.cf ;
  wire \s[17].u.cf0 ;
  wire \s[17].u.cf1 ;
  wire \s[17].u.cf2 ;
  wire \s[17].u.cif ;
  wire \s[17].u.cit ;
  wire \s[17].u.ct ;
  wire \s[17].u.ct0 ;
  wire \s[17].u.ct1 ;
  wire \s[17].u.dn ;
  wire \s[17].u.dnb ;
  wire \s[17].u.done ;
  wire \s[17].u.k0 ;
  wire \s[17].u.k01 ;
  wire \s[17].u.k1 ;
  wire \s[17].u.k2 ;
  wire \s[17].u.kc ;
  wire \s[17].u.kc0 ;
  wire \s[17].u.kc1 ;
  wire \s[17].u.ks ;
  wire \s[17].u.ks0 ;
  wire \s[17].u.ks1 ;
  wire \s[17].u.m00 ;
  wire \s[17].u.m01 ;
  wire \s[17].u.m02 ;
  wire \s[17].u.m10 ;
  wire \s[17].u.m11 ;
  wire \s[17].u.m12 ;
  wire \s[17].u.mcf ;
  wire \s[17].u.mct ;
  wire \s[17].u.msf ;
  wire \s[17].u.mst ;
  wire \s[17].u.q0 ;
  wire \s[17].u.q1 ;
  wire \s[17].u.q2 ;
  wire \s[17].u.rst ;
  wire \s[17].u.sf ;
  wire \s[17].u.sf0 ;
  wire \s[17].u.sf1 ;
  wire \s[17].u.st ;
  wire \s[17].u.st0 ;
  wire \s[17].u.st1 ;
  wire \s[17].u.t0 ;
  wire \s[17].u.t1 ;
  wire \s[17].u.t1a ;
  wire \s[17].u.t1b ;
  wire \s[17].u.t1r ;
  wire \s[17].u.t2 ;
  wire \s[17].u.tr ;
  wire \s[17].u.tsf ;
  wire \s[17].u.tst ;
  wire \s[17].u.wm ;
  wire \s[17].u.wq ;
  wire \s[17].u.x0 ;
  wire \s[17].u.x1 ;
  wire \s[17].u.xd ;
  wire \s[17].u.y0 ;
  wire \s[17].u.y1 ;
  wire \s[17].u.y2 ;
  wire \s[17].u.zif ;
  wire \s[17].u.zit ;
  wire \s[17].u.zt ;
  wire \s[18].u.cf ;
  wire \s[18].u.cf0 ;
  wire \s[18].u.cf1 ;
  wire \s[18].u.cf2 ;
  wire \s[18].u.cif ;
  wire \s[18].u.cit ;
  wire \s[18].u.ct ;
  wire \s[18].u.ct0 ;
  wire \s[18].u.ct1 ;
  wire \s[18].u.dn ;
  wire \s[18].u.dnb ;
  wire \s[18].u.done ;
  wire \s[18].u.k0 ;
  wire \s[18].u.k01 ;
  wire \s[18].u.k1 ;
  wire \s[18].u.k2 ;
  wire \s[18].u.kc ;
  wire \s[18].u.kc0 ;
  wire \s[18].u.kc1 ;
  wire \s[18].u.ks ;
  wire \s[18].u.ks0 ;
  wire \s[18].u.ks1 ;
  wire \s[18].u.m00 ;
  wire \s[18].u.m01 ;
  wire \s[18].u.m02 ;
  wire \s[18].u.m10 ;
  wire \s[18].u.m11 ;
  wire \s[18].u.m12 ;
  wire \s[18].u.mcf ;
  wire \s[18].u.mct ;
  wire \s[18].u.msf ;
  wire \s[18].u.mst ;
  wire \s[18].u.q0 ;
  wire \s[18].u.q1 ;
  wire \s[18].u.q2 ;
  wire \s[18].u.rst ;
  wire \s[18].u.sf ;
  wire \s[18].u.sf0 ;
  wire \s[18].u.sf1 ;
  wire \s[18].u.st ;
  wire \s[18].u.st0 ;
  wire \s[18].u.st1 ;
  wire \s[18].u.t0 ;
  wire \s[18].u.t1 ;
  wire \s[18].u.t1a ;
  wire \s[18].u.t1b ;
  wire \s[18].u.t1r ;
  wire \s[18].u.t2 ;
  wire \s[18].u.tr ;
  wire \s[18].u.tsf ;
  wire \s[18].u.tst ;
  wire \s[18].u.wm ;
  wire \s[18].u.wq ;
  wire \s[18].u.x0 ;
  wire \s[18].u.x1 ;
  wire \s[18].u.xd ;
  wire \s[18].u.y0 ;
  wire \s[18].u.y1 ;
  wire \s[18].u.y2 ;
  wire \s[18].u.zif ;
  wire \s[18].u.zit ;
  wire \s[18].u.zt ;
  wire \s[19].u.cf ;
  wire \s[19].u.cf0 ;
  wire \s[19].u.cf1 ;
  wire \s[19].u.cf2 ;
  wire \s[19].u.cif ;
  wire \s[19].u.cit ;
  wire \s[19].u.ct ;
  wire \s[19].u.ct0 ;
  wire \s[19].u.ct1 ;
  wire \s[19].u.dn ;
  wire \s[19].u.dnb ;
  wire \s[19].u.done ;
  wire \s[19].u.k0 ;
  wire \s[19].u.k01 ;
  wire \s[19].u.k1 ;
  wire \s[19].u.k2 ;
  wire \s[19].u.kc ;
  wire \s[19].u.kc0 ;
  wire \s[19].u.kc1 ;
  wire \s[19].u.ks ;
  wire \s[19].u.ks0 ;
  wire \s[19].u.ks1 ;
  wire \s[19].u.m00 ;
  wire \s[19].u.m01 ;
  wire \s[19].u.m02 ;
  wire \s[19].u.m10 ;
  wire \s[19].u.m11 ;
  wire \s[19].u.m12 ;
  wire \s[19].u.mcf ;
  wire \s[19].u.mct ;
  wire \s[19].u.msf ;
  wire \s[19].u.mst ;
  wire \s[19].u.q0 ;
  wire \s[19].u.q1 ;
  wire \s[19].u.q2 ;
  wire \s[19].u.rst ;
  wire \s[19].u.sf ;
  wire \s[19].u.sf0 ;
  wire \s[19].u.sf1 ;
  wire \s[19].u.st ;
  wire \s[19].u.st0 ;
  wire \s[19].u.st1 ;
  wire \s[19].u.t0 ;
  wire \s[19].u.t1 ;
  wire \s[19].u.t1a ;
  wire \s[19].u.t1b ;
  wire \s[19].u.t1r ;
  wire \s[19].u.t2 ;
  wire \s[19].u.tr ;
  wire \s[19].u.tsf ;
  wire \s[19].u.tst ;
  wire \s[19].u.wm ;
  wire \s[19].u.wq ;
  wire \s[19].u.x0 ;
  wire \s[19].u.x1 ;
  wire \s[19].u.xd ;
  wire \s[19].u.y0 ;
  wire \s[19].u.y1 ;
  wire \s[19].u.y2 ;
  wire \s[19].u.zif ;
  wire \s[19].u.zit ;
  wire \s[19].u.zt ;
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
  wire \s[20].u.cf ;
  wire \s[20].u.cf0 ;
  wire \s[20].u.cf1 ;
  wire \s[20].u.cf2 ;
  wire \s[20].u.cif ;
  wire \s[20].u.cit ;
  wire \s[20].u.ct ;
  wire \s[20].u.ct0 ;
  wire \s[20].u.ct1 ;
  wire \s[20].u.dn ;
  wire \s[20].u.dnb ;
  wire \s[20].u.done ;
  wire \s[20].u.k0 ;
  wire \s[20].u.k01 ;
  wire \s[20].u.k1 ;
  wire \s[20].u.k2 ;
  wire \s[20].u.kc ;
  wire \s[20].u.kc0 ;
  wire \s[20].u.kc1 ;
  wire \s[20].u.ks ;
  wire \s[20].u.ks0 ;
  wire \s[20].u.ks1 ;
  wire \s[20].u.m00 ;
  wire \s[20].u.m01 ;
  wire \s[20].u.m02 ;
  wire \s[20].u.m10 ;
  wire \s[20].u.m11 ;
  wire \s[20].u.m12 ;
  wire \s[20].u.mcf ;
  wire \s[20].u.mct ;
  wire \s[20].u.msf ;
  wire \s[20].u.mst ;
  wire \s[20].u.q0 ;
  wire \s[20].u.q1 ;
  wire \s[20].u.q2 ;
  wire \s[20].u.rst ;
  wire \s[20].u.sf ;
  wire \s[20].u.sf0 ;
  wire \s[20].u.sf1 ;
  wire \s[20].u.st ;
  wire \s[20].u.st0 ;
  wire \s[20].u.st1 ;
  wire \s[20].u.t0 ;
  wire \s[20].u.t1 ;
  wire \s[20].u.t1a ;
  wire \s[20].u.t1b ;
  wire \s[20].u.t1r ;
  wire \s[20].u.t2 ;
  wire \s[20].u.tr ;
  wire \s[20].u.tsf ;
  wire \s[20].u.tst ;
  wire \s[20].u.wm ;
  wire \s[20].u.wq ;
  wire \s[20].u.x0 ;
  wire \s[20].u.x1 ;
  wire \s[20].u.xd ;
  wire \s[20].u.y0 ;
  wire \s[20].u.y1 ;
  wire \s[20].u.y2 ;
  wire \s[20].u.zif ;
  wire \s[20].u.zit ;
  wire \s[20].u.zt ;
  wire \s[21].u.cf ;
  wire \s[21].u.cf0 ;
  wire \s[21].u.cf1 ;
  wire \s[21].u.cf2 ;
  wire \s[21].u.cif ;
  wire \s[21].u.cit ;
  wire \s[21].u.ct ;
  wire \s[21].u.ct0 ;
  wire \s[21].u.ct1 ;
  wire \s[21].u.dn ;
  wire \s[21].u.dnb ;
  wire \s[21].u.done ;
  wire \s[21].u.k0 ;
  wire \s[21].u.k01 ;
  wire \s[21].u.k1 ;
  wire \s[21].u.k2 ;
  wire \s[21].u.kc ;
  wire \s[21].u.kc0 ;
  wire \s[21].u.kc1 ;
  wire \s[21].u.ks ;
  wire \s[21].u.ks0 ;
  wire \s[21].u.ks1 ;
  wire \s[21].u.m00 ;
  wire \s[21].u.m01 ;
  wire \s[21].u.m02 ;
  wire \s[21].u.m10 ;
  wire \s[21].u.m11 ;
  wire \s[21].u.m12 ;
  wire \s[21].u.mcf ;
  wire \s[21].u.mct ;
  wire \s[21].u.msf ;
  wire \s[21].u.mst ;
  wire \s[21].u.q0 ;
  wire \s[21].u.q1 ;
  wire \s[21].u.q2 ;
  wire \s[21].u.rst ;
  wire \s[21].u.sf ;
  wire \s[21].u.sf0 ;
  wire \s[21].u.sf1 ;
  wire \s[21].u.st ;
  wire \s[21].u.st0 ;
  wire \s[21].u.st1 ;
  wire \s[21].u.t0 ;
  wire \s[21].u.t1 ;
  wire \s[21].u.t1a ;
  wire \s[21].u.t1b ;
  wire \s[21].u.t1r ;
  wire \s[21].u.t2 ;
  wire \s[21].u.tr ;
  wire \s[21].u.tsf ;
  wire \s[21].u.tst ;
  wire \s[21].u.wm ;
  wire \s[21].u.wq ;
  wire \s[21].u.x0 ;
  wire \s[21].u.x1 ;
  wire \s[21].u.xd ;
  wire \s[21].u.y0 ;
  wire \s[21].u.y1 ;
  wire \s[21].u.y2 ;
  wire \s[21].u.zif ;
  wire \s[21].u.zit ;
  wire \s[21].u.zt ;
  wire \s[22].u.cf ;
  wire \s[22].u.cf0 ;
  wire \s[22].u.cf1 ;
  wire \s[22].u.cf2 ;
  wire \s[22].u.cif ;
  wire \s[22].u.cit ;
  wire \s[22].u.ct ;
  wire \s[22].u.ct0 ;
  wire \s[22].u.ct1 ;
  wire \s[22].u.dn ;
  wire \s[22].u.dnb ;
  wire \s[22].u.done ;
  wire \s[22].u.k0 ;
  wire \s[22].u.k01 ;
  wire \s[22].u.k1 ;
  wire \s[22].u.k2 ;
  wire \s[22].u.kc ;
  wire \s[22].u.kc0 ;
  wire \s[22].u.kc1 ;
  wire \s[22].u.ks ;
  wire \s[22].u.ks0 ;
  wire \s[22].u.ks1 ;
  wire \s[22].u.m00 ;
  wire \s[22].u.m01 ;
  wire \s[22].u.m02 ;
  wire \s[22].u.m10 ;
  wire \s[22].u.m11 ;
  wire \s[22].u.m12 ;
  wire \s[22].u.mcf ;
  wire \s[22].u.mct ;
  wire \s[22].u.msf ;
  wire \s[22].u.mst ;
  wire \s[22].u.q0 ;
  wire \s[22].u.q1 ;
  wire \s[22].u.q2 ;
  wire \s[22].u.rst ;
  wire \s[22].u.sf ;
  wire \s[22].u.sf0 ;
  wire \s[22].u.sf1 ;
  wire \s[22].u.st ;
  wire \s[22].u.st0 ;
  wire \s[22].u.st1 ;
  wire \s[22].u.t0 ;
  wire \s[22].u.t1 ;
  wire \s[22].u.t1a ;
  wire \s[22].u.t1b ;
  wire \s[22].u.t1r ;
  wire \s[22].u.t2 ;
  wire \s[22].u.tr ;
  wire \s[22].u.tsf ;
  wire \s[22].u.tst ;
  wire \s[22].u.wm ;
  wire \s[22].u.wq ;
  wire \s[22].u.x0 ;
  wire \s[22].u.x1 ;
  wire \s[22].u.xd ;
  wire \s[22].u.y0 ;
  wire \s[22].u.y1 ;
  wire \s[22].u.y2 ;
  wire \s[22].u.zif ;
  wire \s[22].u.zit ;
  wire \s[22].u.zt ;
  wire \s[23].u.cf ;
  wire \s[23].u.cf0 ;
  wire \s[23].u.cf1 ;
  wire \s[23].u.cf2 ;
  wire \s[23].u.cif ;
  wire \s[23].u.cit ;
  wire \s[23].u.ct ;
  wire \s[23].u.ct0 ;
  wire \s[23].u.ct1 ;
  wire \s[23].u.dn ;
  wire \s[23].u.dnb ;
  wire \s[23].u.done ;
  wire \s[23].u.k0 ;
  wire \s[23].u.k01 ;
  wire \s[23].u.k1 ;
  wire \s[23].u.k2 ;
  wire \s[23].u.kc ;
  wire \s[23].u.kc0 ;
  wire \s[23].u.kc1 ;
  wire \s[23].u.ks ;
  wire \s[23].u.ks0 ;
  wire \s[23].u.ks1 ;
  wire \s[23].u.m00 ;
  wire \s[23].u.m01 ;
  wire \s[23].u.m02 ;
  wire \s[23].u.m10 ;
  wire \s[23].u.m11 ;
  wire \s[23].u.m12 ;
  wire \s[23].u.mcf ;
  wire \s[23].u.mct ;
  wire \s[23].u.msf ;
  wire \s[23].u.mst ;
  wire \s[23].u.q0 ;
  wire \s[23].u.q1 ;
  wire \s[23].u.q2 ;
  wire \s[23].u.rst ;
  wire \s[23].u.sf ;
  wire \s[23].u.sf0 ;
  wire \s[23].u.sf1 ;
  wire \s[23].u.st ;
  wire \s[23].u.st0 ;
  wire \s[23].u.st1 ;
  wire \s[23].u.t0 ;
  wire \s[23].u.t1 ;
  wire \s[23].u.t1a ;
  wire \s[23].u.t1b ;
  wire \s[23].u.t1r ;
  wire \s[23].u.t2 ;
  wire \s[23].u.tr ;
  wire \s[23].u.tsf ;
  wire \s[23].u.tst ;
  wire \s[23].u.wm ;
  wire \s[23].u.wq ;
  wire \s[23].u.x0 ;
  wire \s[23].u.x1 ;
  wire \s[23].u.xd ;
  wire \s[23].u.y0 ;
  wire \s[23].u.y1 ;
  wire \s[23].u.y2 ;
  wire \s[23].u.zif ;
  wire \s[23].u.zit ;
  wire \s[23].u.zt ;
  wire \s[24].u.cf ;
  wire \s[24].u.cf0 ;
  wire \s[24].u.cf1 ;
  wire \s[24].u.cf2 ;
  wire \s[24].u.cif ;
  wire \s[24].u.cit ;
  wire \s[24].u.ct ;
  wire \s[24].u.ct0 ;
  wire \s[24].u.ct1 ;
  wire \s[24].u.dn ;
  wire \s[24].u.dnb ;
  wire \s[24].u.done ;
  wire \s[24].u.k0 ;
  wire \s[24].u.k01 ;
  wire \s[24].u.k1 ;
  wire \s[24].u.k2 ;
  wire \s[24].u.kc ;
  wire \s[24].u.kc0 ;
  wire \s[24].u.kc1 ;
  wire \s[24].u.ks ;
  wire \s[24].u.ks0 ;
  wire \s[24].u.ks1 ;
  wire \s[24].u.m00 ;
  wire \s[24].u.m01 ;
  wire \s[24].u.m02 ;
  wire \s[24].u.m10 ;
  wire \s[24].u.m11 ;
  wire \s[24].u.m12 ;
  wire \s[24].u.mcf ;
  wire \s[24].u.mct ;
  wire \s[24].u.msf ;
  wire \s[24].u.mst ;
  wire \s[24].u.q0 ;
  wire \s[24].u.q1 ;
  wire \s[24].u.q2 ;
  wire \s[24].u.rst ;
  wire \s[24].u.sf ;
  wire \s[24].u.sf0 ;
  wire \s[24].u.sf1 ;
  wire \s[24].u.st ;
  wire \s[24].u.st0 ;
  wire \s[24].u.st1 ;
  wire \s[24].u.t0 ;
  wire \s[24].u.t1 ;
  wire \s[24].u.t1a ;
  wire \s[24].u.t1b ;
  wire \s[24].u.t1r ;
  wire \s[24].u.t2 ;
  wire \s[24].u.tr ;
  wire \s[24].u.tsf ;
  wire \s[24].u.tst ;
  wire \s[24].u.wm ;
  wire \s[24].u.wq ;
  wire \s[24].u.x0 ;
  wire \s[24].u.x1 ;
  wire \s[24].u.xd ;
  wire \s[24].u.y0 ;
  wire \s[24].u.y1 ;
  wire \s[24].u.y2 ;
  wire \s[24].u.zif ;
  wire \s[24].u.zit ;
  wire \s[24].u.zt ;
  wire \s[25].u.cf ;
  wire \s[25].u.cf0 ;
  wire \s[25].u.cf1 ;
  wire \s[25].u.cf2 ;
  wire \s[25].u.cif ;
  wire \s[25].u.cit ;
  wire \s[25].u.ct ;
  wire \s[25].u.ct0 ;
  wire \s[25].u.ct1 ;
  wire \s[25].u.dn ;
  wire \s[25].u.dnb ;
  wire \s[25].u.done ;
  wire \s[25].u.k0 ;
  wire \s[25].u.k01 ;
  wire \s[25].u.k1 ;
  wire \s[25].u.k2 ;
  wire \s[25].u.kc ;
  wire \s[25].u.kc0 ;
  wire \s[25].u.kc1 ;
  wire \s[25].u.ks ;
  wire \s[25].u.ks0 ;
  wire \s[25].u.ks1 ;
  wire \s[25].u.m00 ;
  wire \s[25].u.m01 ;
  wire \s[25].u.m02 ;
  wire \s[25].u.m10 ;
  wire \s[25].u.m11 ;
  wire \s[25].u.m12 ;
  wire \s[25].u.mcf ;
  wire \s[25].u.mct ;
  wire \s[25].u.msf ;
  wire \s[25].u.mst ;
  wire \s[25].u.q0 ;
  wire \s[25].u.q1 ;
  wire \s[25].u.q2 ;
  wire \s[25].u.rst ;
  wire \s[25].u.sf ;
  wire \s[25].u.sf0 ;
  wire \s[25].u.sf1 ;
  wire \s[25].u.st ;
  wire \s[25].u.st0 ;
  wire \s[25].u.st1 ;
  wire \s[25].u.t0 ;
  wire \s[25].u.t1 ;
  wire \s[25].u.t1a ;
  wire \s[25].u.t1b ;
  wire \s[25].u.t1r ;
  wire \s[25].u.t2 ;
  wire \s[25].u.tr ;
  wire \s[25].u.tsf ;
  wire \s[25].u.tst ;
  wire \s[25].u.wm ;
  wire \s[25].u.wq ;
  wire \s[25].u.x0 ;
  wire \s[25].u.x1 ;
  wire \s[25].u.xd ;
  wire \s[25].u.y0 ;
  wire \s[25].u.y1 ;
  wire \s[25].u.y2 ;
  wire \s[25].u.zif ;
  wire \s[25].u.zit ;
  wire \s[25].u.zt ;
  wire \s[26].u.cf ;
  wire \s[26].u.cf0 ;
  wire \s[26].u.cf1 ;
  wire \s[26].u.cf2 ;
  wire \s[26].u.cif ;
  wire \s[26].u.cit ;
  wire \s[26].u.ct ;
  wire \s[26].u.ct0 ;
  wire \s[26].u.ct1 ;
  wire \s[26].u.dn ;
  wire \s[26].u.dnb ;
  wire \s[26].u.done ;
  wire \s[26].u.k0 ;
  wire \s[26].u.k01 ;
  wire \s[26].u.k1 ;
  wire \s[26].u.k2 ;
  wire \s[26].u.kc ;
  wire \s[26].u.kc0 ;
  wire \s[26].u.kc1 ;
  wire \s[26].u.ks ;
  wire \s[26].u.ks0 ;
  wire \s[26].u.ks1 ;
  wire \s[26].u.m00 ;
  wire \s[26].u.m01 ;
  wire \s[26].u.m02 ;
  wire \s[26].u.m10 ;
  wire \s[26].u.m11 ;
  wire \s[26].u.m12 ;
  wire \s[26].u.mcf ;
  wire \s[26].u.mct ;
  wire \s[26].u.msf ;
  wire \s[26].u.mst ;
  wire \s[26].u.q0 ;
  wire \s[26].u.q1 ;
  wire \s[26].u.q2 ;
  wire \s[26].u.rst ;
  wire \s[26].u.sf ;
  wire \s[26].u.sf0 ;
  wire \s[26].u.sf1 ;
  wire \s[26].u.st ;
  wire \s[26].u.st0 ;
  wire \s[26].u.st1 ;
  wire \s[26].u.t0 ;
  wire \s[26].u.t1 ;
  wire \s[26].u.t1a ;
  wire \s[26].u.t1b ;
  wire \s[26].u.t1r ;
  wire \s[26].u.t2 ;
  wire \s[26].u.tr ;
  wire \s[26].u.tsf ;
  wire \s[26].u.tst ;
  wire \s[26].u.wm ;
  wire \s[26].u.wq ;
  wire \s[26].u.x0 ;
  wire \s[26].u.x1 ;
  wire \s[26].u.xd ;
  wire \s[26].u.y0 ;
  wire \s[26].u.y1 ;
  wire \s[26].u.y2 ;
  wire \s[26].u.zif ;
  wire \s[26].u.zit ;
  wire \s[26].u.zt ;
  wire \s[27].u.cf ;
  wire \s[27].u.cf0 ;
  wire \s[27].u.cf1 ;
  wire \s[27].u.cf2 ;
  wire \s[27].u.cif ;
  wire \s[27].u.cit ;
  wire \s[27].u.ct ;
  wire \s[27].u.ct0 ;
  wire \s[27].u.ct1 ;
  wire \s[27].u.dn ;
  wire \s[27].u.dnb ;
  wire \s[27].u.done ;
  wire \s[27].u.k0 ;
  wire \s[27].u.k01 ;
  wire \s[27].u.k1 ;
  wire \s[27].u.k2 ;
  wire \s[27].u.kc ;
  wire \s[27].u.kc0 ;
  wire \s[27].u.kc1 ;
  wire \s[27].u.ks ;
  wire \s[27].u.ks0 ;
  wire \s[27].u.ks1 ;
  wire \s[27].u.m00 ;
  wire \s[27].u.m01 ;
  wire \s[27].u.m02 ;
  wire \s[27].u.m10 ;
  wire \s[27].u.m11 ;
  wire \s[27].u.m12 ;
  wire \s[27].u.mcf ;
  wire \s[27].u.mct ;
  wire \s[27].u.msf ;
  wire \s[27].u.mst ;
  wire \s[27].u.q0 ;
  wire \s[27].u.q1 ;
  wire \s[27].u.q2 ;
  wire \s[27].u.rst ;
  wire \s[27].u.sf ;
  wire \s[27].u.sf0 ;
  wire \s[27].u.sf1 ;
  wire \s[27].u.st ;
  wire \s[27].u.st0 ;
  wire \s[27].u.st1 ;
  wire \s[27].u.t0 ;
  wire \s[27].u.t1 ;
  wire \s[27].u.t1a ;
  wire \s[27].u.t1b ;
  wire \s[27].u.t1r ;
  wire \s[27].u.t2 ;
  wire \s[27].u.tr ;
  wire \s[27].u.tsf ;
  wire \s[27].u.tst ;
  wire \s[27].u.wm ;
  wire \s[27].u.wq ;
  wire \s[27].u.x0 ;
  wire \s[27].u.x1 ;
  wire \s[27].u.xd ;
  wire \s[27].u.y0 ;
  wire \s[27].u.y1 ;
  wire \s[27].u.y2 ;
  wire \s[27].u.zif ;
  wire \s[27].u.zit ;
  wire \s[27].u.zt ;
  wire \s[28].u.cf ;
  wire \s[28].u.cf0 ;
  wire \s[28].u.cf1 ;
  wire \s[28].u.cf2 ;
  wire \s[28].u.cif ;
  wire \s[28].u.cit ;
  wire \s[28].u.ct ;
  wire \s[28].u.ct0 ;
  wire \s[28].u.ct1 ;
  wire \s[28].u.dn ;
  wire \s[28].u.dnb ;
  wire \s[28].u.done ;
  wire \s[28].u.k0 ;
  wire \s[28].u.k01 ;
  wire \s[28].u.k1 ;
  wire \s[28].u.k2 ;
  wire \s[28].u.kc ;
  wire \s[28].u.kc0 ;
  wire \s[28].u.kc1 ;
  wire \s[28].u.ks ;
  wire \s[28].u.ks0 ;
  wire \s[28].u.ks1 ;
  wire \s[28].u.m00 ;
  wire \s[28].u.m01 ;
  wire \s[28].u.m02 ;
  wire \s[28].u.m10 ;
  wire \s[28].u.m11 ;
  wire \s[28].u.m12 ;
  wire \s[28].u.mcf ;
  wire \s[28].u.mct ;
  wire \s[28].u.msf ;
  wire \s[28].u.mst ;
  wire \s[28].u.q0 ;
  wire \s[28].u.q1 ;
  wire \s[28].u.q2 ;
  wire \s[28].u.rst ;
  wire \s[28].u.sf ;
  wire \s[28].u.sf0 ;
  wire \s[28].u.sf1 ;
  wire \s[28].u.st ;
  wire \s[28].u.st0 ;
  wire \s[28].u.st1 ;
  wire \s[28].u.t0 ;
  wire \s[28].u.t1 ;
  wire \s[28].u.t1a ;
  wire \s[28].u.t1b ;
  wire \s[28].u.t1r ;
  wire \s[28].u.t2 ;
  wire \s[28].u.tr ;
  wire \s[28].u.tsf ;
  wire \s[28].u.tst ;
  wire \s[28].u.wm ;
  wire \s[28].u.wq ;
  wire \s[28].u.x0 ;
  wire \s[28].u.x1 ;
  wire \s[28].u.xd ;
  wire \s[28].u.y0 ;
  wire \s[28].u.y1 ;
  wire \s[28].u.y2 ;
  wire \s[28].u.zif ;
  wire \s[28].u.zit ;
  wire \s[28].u.zt ;
  wire \s[29].u.cf ;
  wire \s[29].u.cf0 ;
  wire \s[29].u.cf1 ;
  wire \s[29].u.cf2 ;
  wire \s[29].u.cif ;
  wire \s[29].u.cit ;
  wire \s[29].u.ct ;
  wire \s[29].u.ct0 ;
  wire \s[29].u.ct1 ;
  wire \s[29].u.dn ;
  wire \s[29].u.dnb ;
  wire \s[29].u.done ;
  wire \s[29].u.k0 ;
  wire \s[29].u.k01 ;
  wire \s[29].u.k1 ;
  wire \s[29].u.k2 ;
  wire \s[29].u.kc ;
  wire \s[29].u.kc0 ;
  wire \s[29].u.kc1 ;
  wire \s[29].u.ks ;
  wire \s[29].u.ks0 ;
  wire \s[29].u.ks1 ;
  wire \s[29].u.m00 ;
  wire \s[29].u.m01 ;
  wire \s[29].u.m02 ;
  wire \s[29].u.m10 ;
  wire \s[29].u.m11 ;
  wire \s[29].u.m12 ;
  wire \s[29].u.mcf ;
  wire \s[29].u.mct ;
  wire \s[29].u.msf ;
  wire \s[29].u.mst ;
  wire \s[29].u.q0 ;
  wire \s[29].u.q1 ;
  wire \s[29].u.q2 ;
  wire \s[29].u.rst ;
  wire \s[29].u.sf ;
  wire \s[29].u.sf0 ;
  wire \s[29].u.sf1 ;
  wire \s[29].u.st ;
  wire \s[29].u.st0 ;
  wire \s[29].u.st1 ;
  wire \s[29].u.t0 ;
  wire \s[29].u.t1 ;
  wire \s[29].u.t1a ;
  wire \s[29].u.t1b ;
  wire \s[29].u.t1r ;
  wire \s[29].u.t2 ;
  wire \s[29].u.tr ;
  wire \s[29].u.tsf ;
  wire \s[29].u.tst ;
  wire \s[29].u.wm ;
  wire \s[29].u.wq ;
  wire \s[29].u.x0 ;
  wire \s[29].u.x1 ;
  wire \s[29].u.xd ;
  wire \s[29].u.y0 ;
  wire \s[29].u.y1 ;
  wire \s[29].u.y2 ;
  wire \s[29].u.zif ;
  wire \s[29].u.zit ;
  wire \s[29].u.zt ;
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
  wire \s[30].u.cf ;
  wire \s[30].u.cf0 ;
  wire \s[30].u.cf1 ;
  wire \s[30].u.cf2 ;
  wire \s[30].u.cif ;
  wire \s[30].u.cit ;
  wire \s[30].u.ct ;
  wire \s[30].u.ct0 ;
  wire \s[30].u.ct1 ;
  wire \s[30].u.dn ;
  wire \s[30].u.dnb ;
  wire \s[30].u.done ;
  wire \s[30].u.k0 ;
  wire \s[30].u.k01 ;
  wire \s[30].u.k1 ;
  wire \s[30].u.k2 ;
  wire \s[30].u.kc ;
  wire \s[30].u.kc0 ;
  wire \s[30].u.kc1 ;
  wire \s[30].u.ks ;
  wire \s[30].u.ks0 ;
  wire \s[30].u.ks1 ;
  wire \s[30].u.m00 ;
  wire \s[30].u.m01 ;
  wire \s[30].u.m02 ;
  wire \s[30].u.m10 ;
  wire \s[30].u.m11 ;
  wire \s[30].u.m12 ;
  wire \s[30].u.mcf ;
  wire \s[30].u.mct ;
  wire \s[30].u.msf ;
  wire \s[30].u.mst ;
  wire \s[30].u.q0 ;
  wire \s[30].u.q1 ;
  wire \s[30].u.q2 ;
  wire \s[30].u.rst ;
  wire \s[30].u.sf ;
  wire \s[30].u.sf0 ;
  wire \s[30].u.sf1 ;
  wire \s[30].u.st ;
  wire \s[30].u.st0 ;
  wire \s[30].u.st1 ;
  wire \s[30].u.t0 ;
  wire \s[30].u.t1 ;
  wire \s[30].u.t1a ;
  wire \s[30].u.t1b ;
  wire \s[30].u.t1r ;
  wire \s[30].u.t2 ;
  wire \s[30].u.tr ;
  wire \s[30].u.tsf ;
  wire \s[30].u.tst ;
  wire \s[30].u.wm ;
  wire \s[30].u.wq ;
  wire \s[30].u.x0 ;
  wire \s[30].u.x1 ;
  wire \s[30].u.xd ;
  wire \s[30].u.y0 ;
  wire \s[30].u.y1 ;
  wire \s[30].u.y2 ;
  wire \s[30].u.zif ;
  wire \s[30].u.zit ;
  wire \s[30].u.zt ;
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
  wire \s[5].u.cf ;
  wire \s[5].u.cf0 ;
  wire \s[5].u.cf1 ;
  wire \s[5].u.cf2 ;
  wire \s[5].u.cif ;
  wire \s[5].u.cit ;
  wire \s[5].u.ct ;
  wire \s[5].u.ct0 ;
  wire \s[5].u.ct1 ;
  wire \s[5].u.dn ;
  wire \s[5].u.dnb ;
  wire \s[5].u.done ;
  wire \s[5].u.k0 ;
  wire \s[5].u.k01 ;
  wire \s[5].u.k1 ;
  wire \s[5].u.k2 ;
  wire \s[5].u.kc ;
  wire \s[5].u.kc0 ;
  wire \s[5].u.kc1 ;
  wire \s[5].u.ks ;
  wire \s[5].u.ks0 ;
  wire \s[5].u.ks1 ;
  wire \s[5].u.m00 ;
  wire \s[5].u.m01 ;
  wire \s[5].u.m02 ;
  wire \s[5].u.m10 ;
  wire \s[5].u.m11 ;
  wire \s[5].u.m12 ;
  wire \s[5].u.mcf ;
  wire \s[5].u.mct ;
  wire \s[5].u.msf ;
  wire \s[5].u.mst ;
  wire \s[5].u.q0 ;
  wire \s[5].u.q1 ;
  wire \s[5].u.q2 ;
  wire \s[5].u.rst ;
  wire \s[5].u.sf ;
  wire \s[5].u.sf0 ;
  wire \s[5].u.sf1 ;
  wire \s[5].u.st ;
  wire \s[5].u.st0 ;
  wire \s[5].u.st1 ;
  wire \s[5].u.t0 ;
  wire \s[5].u.t1 ;
  wire \s[5].u.t1a ;
  wire \s[5].u.t1b ;
  wire \s[5].u.t1r ;
  wire \s[5].u.t2 ;
  wire \s[5].u.tr ;
  wire \s[5].u.tsf ;
  wire \s[5].u.tst ;
  wire \s[5].u.wm ;
  wire \s[5].u.wq ;
  wire \s[5].u.x0 ;
  wire \s[5].u.x1 ;
  wire \s[5].u.xd ;
  wire \s[5].u.y0 ;
  wire \s[5].u.y1 ;
  wire \s[5].u.y2 ;
  wire \s[5].u.zif ;
  wire \s[5].u.zit ;
  wire \s[5].u.zt ;
  wire \s[6].u.cf ;
  wire \s[6].u.cf0 ;
  wire \s[6].u.cf1 ;
  wire \s[6].u.cf2 ;
  wire \s[6].u.cif ;
  wire \s[6].u.cit ;
  wire \s[6].u.ct ;
  wire \s[6].u.ct0 ;
  wire \s[6].u.ct1 ;
  wire \s[6].u.dn ;
  wire \s[6].u.dnb ;
  wire \s[6].u.done ;
  wire \s[6].u.k0 ;
  wire \s[6].u.k01 ;
  wire \s[6].u.k1 ;
  wire \s[6].u.k2 ;
  wire \s[6].u.kc ;
  wire \s[6].u.kc0 ;
  wire \s[6].u.kc1 ;
  wire \s[6].u.ks ;
  wire \s[6].u.ks0 ;
  wire \s[6].u.ks1 ;
  wire \s[6].u.m00 ;
  wire \s[6].u.m01 ;
  wire \s[6].u.m02 ;
  wire \s[6].u.m10 ;
  wire \s[6].u.m11 ;
  wire \s[6].u.m12 ;
  wire \s[6].u.mcf ;
  wire \s[6].u.mct ;
  wire \s[6].u.msf ;
  wire \s[6].u.mst ;
  wire \s[6].u.q0 ;
  wire \s[6].u.q1 ;
  wire \s[6].u.q2 ;
  wire \s[6].u.rst ;
  wire \s[6].u.sf ;
  wire \s[6].u.sf0 ;
  wire \s[6].u.sf1 ;
  wire \s[6].u.st ;
  wire \s[6].u.st0 ;
  wire \s[6].u.st1 ;
  wire \s[6].u.t0 ;
  wire \s[6].u.t1 ;
  wire \s[6].u.t1a ;
  wire \s[6].u.t1b ;
  wire \s[6].u.t1r ;
  wire \s[6].u.t2 ;
  wire \s[6].u.tr ;
  wire \s[6].u.tsf ;
  wire \s[6].u.tst ;
  wire \s[6].u.wm ;
  wire \s[6].u.wq ;
  wire \s[6].u.x0 ;
  wire \s[6].u.x1 ;
  wire \s[6].u.xd ;
  wire \s[6].u.y0 ;
  wire \s[6].u.y1 ;
  wire \s[6].u.y2 ;
  wire \s[6].u.zif ;
  wire \s[6].u.zit ;
  wire \s[6].u.zt ;
  wire \s[7].u.cf ;
  wire \s[7].u.cf0 ;
  wire \s[7].u.cf1 ;
  wire \s[7].u.cf2 ;
  wire \s[7].u.cif ;
  wire \s[7].u.cit ;
  wire \s[7].u.ct ;
  wire \s[7].u.ct0 ;
  wire \s[7].u.ct1 ;
  wire \s[7].u.dn ;
  wire \s[7].u.dnb ;
  wire \s[7].u.done ;
  wire \s[7].u.k0 ;
  wire \s[7].u.k01 ;
  wire \s[7].u.k1 ;
  wire \s[7].u.k2 ;
  wire \s[7].u.kc ;
  wire \s[7].u.kc0 ;
  wire \s[7].u.kc1 ;
  wire \s[7].u.ks ;
  wire \s[7].u.ks0 ;
  wire \s[7].u.ks1 ;
  wire \s[7].u.m00 ;
  wire \s[7].u.m01 ;
  wire \s[7].u.m02 ;
  wire \s[7].u.m10 ;
  wire \s[7].u.m11 ;
  wire \s[7].u.m12 ;
  wire \s[7].u.mcf ;
  wire \s[7].u.mct ;
  wire \s[7].u.msf ;
  wire \s[7].u.mst ;
  wire \s[7].u.q0 ;
  wire \s[7].u.q1 ;
  wire \s[7].u.q2 ;
  wire \s[7].u.rst ;
  wire \s[7].u.sf ;
  wire \s[7].u.sf0 ;
  wire \s[7].u.sf1 ;
  wire \s[7].u.st ;
  wire \s[7].u.st0 ;
  wire \s[7].u.st1 ;
  wire \s[7].u.t0 ;
  wire \s[7].u.t1 ;
  wire \s[7].u.t1a ;
  wire \s[7].u.t1b ;
  wire \s[7].u.t1r ;
  wire \s[7].u.t2 ;
  wire \s[7].u.tr ;
  wire \s[7].u.tsf ;
  wire \s[7].u.tst ;
  wire \s[7].u.wm ;
  wire \s[7].u.wq ;
  wire \s[7].u.x0 ;
  wire \s[7].u.x1 ;
  wire \s[7].u.xd ;
  wire \s[7].u.y0 ;
  wire \s[7].u.y1 ;
  wire \s[7].u.y2 ;
  wire \s[7].u.zif ;
  wire \s[7].u.zit ;
  wire \s[7].u.zt ;
  wire \s[8].u.cf ;
  wire \s[8].u.cf0 ;
  wire \s[8].u.cf1 ;
  wire \s[8].u.cf2 ;
  wire \s[8].u.cif ;
  wire \s[8].u.cit ;
  wire \s[8].u.ct ;
  wire \s[8].u.ct0 ;
  wire \s[8].u.ct1 ;
  wire \s[8].u.dn ;
  wire \s[8].u.dnb ;
  wire \s[8].u.done ;
  wire \s[8].u.k0 ;
  wire \s[8].u.k01 ;
  wire \s[8].u.k1 ;
  wire \s[8].u.k2 ;
  wire \s[8].u.kc ;
  wire \s[8].u.kc0 ;
  wire \s[8].u.kc1 ;
  wire \s[8].u.ks ;
  wire \s[8].u.ks0 ;
  wire \s[8].u.ks1 ;
  wire \s[8].u.m00 ;
  wire \s[8].u.m01 ;
  wire \s[8].u.m02 ;
  wire \s[8].u.m10 ;
  wire \s[8].u.m11 ;
  wire \s[8].u.m12 ;
  wire \s[8].u.mcf ;
  wire \s[8].u.mct ;
  wire \s[8].u.msf ;
  wire \s[8].u.mst ;
  wire \s[8].u.q0 ;
  wire \s[8].u.q1 ;
  wire \s[8].u.q2 ;
  wire \s[8].u.rst ;
  wire \s[8].u.sf ;
  wire \s[8].u.sf0 ;
  wire \s[8].u.sf1 ;
  wire \s[8].u.st ;
  wire \s[8].u.st0 ;
  wire \s[8].u.st1 ;
  wire \s[8].u.t0 ;
  wire \s[8].u.t1 ;
  wire \s[8].u.t1a ;
  wire \s[8].u.t1b ;
  wire \s[8].u.t1r ;
  wire \s[8].u.t2 ;
  wire \s[8].u.tr ;
  wire \s[8].u.tsf ;
  wire \s[8].u.tst ;
  wire \s[8].u.wm ;
  wire \s[8].u.wq ;
  wire \s[8].u.x0 ;
  wire \s[8].u.x1 ;
  wire \s[8].u.xd ;
  wire \s[8].u.y0 ;
  wire \s[8].u.y1 ;
  wire \s[8].u.y2 ;
  wire \s[8].u.zif ;
  wire \s[8].u.zit ;
  wire \s[8].u.zt ;
  wire \s[9].u.cf ;
  wire \s[9].u.cf0 ;
  wire \s[9].u.cf1 ;
  wire \s[9].u.cf2 ;
  wire \s[9].u.cif ;
  wire \s[9].u.cit ;
  wire \s[9].u.ct ;
  wire \s[9].u.ct0 ;
  wire \s[9].u.ct1 ;
  wire \s[9].u.dn ;
  wire \s[9].u.dnb ;
  wire \s[9].u.done ;
  wire \s[9].u.k0 ;
  wire \s[9].u.k01 ;
  wire \s[9].u.k1 ;
  wire \s[9].u.k2 ;
  wire \s[9].u.kc ;
  wire \s[9].u.kc0 ;
  wire \s[9].u.kc1 ;
  wire \s[9].u.ks ;
  wire \s[9].u.ks0 ;
  wire \s[9].u.ks1 ;
  wire \s[9].u.m00 ;
  wire \s[9].u.m01 ;
  wire \s[9].u.m02 ;
  wire \s[9].u.m10 ;
  wire \s[9].u.m11 ;
  wire \s[9].u.m12 ;
  wire \s[9].u.mcf ;
  wire \s[9].u.mct ;
  wire \s[9].u.msf ;
  wire \s[9].u.mst ;
  wire \s[9].u.q0 ;
  wire \s[9].u.q1 ;
  wire \s[9].u.q2 ;
  wire \s[9].u.rst ;
  wire \s[9].u.sf ;
  wire \s[9].u.sf0 ;
  wire \s[9].u.sf1 ;
  wire \s[9].u.st ;
  wire \s[9].u.st0 ;
  wire \s[9].u.st1 ;
  wire \s[9].u.t0 ;
  wire \s[9].u.t1 ;
  wire \s[9].u.t1a ;
  wire \s[9].u.t1b ;
  wire \s[9].u.t1r ;
  wire \s[9].u.t2 ;
  wire \s[9].u.tr ;
  wire \s[9].u.tsf ;
  wire \s[9].u.tst ;
  wire \s[9].u.wm ;
  wire \s[9].u.wq ;
  wire \s[9].u.x0 ;
  wire \s[9].u.x1 ;
  wire \s[9].u.xd ;
  wire \s[9].u.y0 ;
  wire \s[9].u.y1 ;
  wire \s[9].u.y2 ;
  wire \s[9].u.zif ;
  wire \s[9].u.zit ;
  wire \s[9].u.zt ;
  wire [30:0] \u_tree.d ;
  wire [61:1] \u_tree.h ;
  wire \u_tree.y ;
  wire [30:0] y0;
  wire [30:0] y1;
  wire [30:0] y2;
  wire [30:0] zt;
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
  g_or \s[10].u.u_cf  (
    .a(\s[10].u.cf0 ),
    .b(\s[10].u.cf2 ),
    .y(\s[10].u.cf )
  );
  g_or \s[10].u.u_cf0  (
    .a(\s[10].u.m00 ),
    .b(\s[10].u.m01 ),
    .y(\s[10].u.cf0 )
  );
  g_or \s[10].u.u_cf1  (
    .a(\s[10].u.y0 ),
    .b(\s[10].u.y1 ),
    .y(\s[10].u.cf1 )
  );
  g_or \s[10].u.u_cf2  (
    .a(\s[10].u.m10 ),
    .b(\s[10].u.cf1 ),
    .y(\s[10].u.cf2 )
  );
  g_or \s[10].u.u_ct  (
    .a(\s[10].u.ct0 ),
    .b(\s[10].u.ct1 ),
    .y(\s[10].u.ct )
  );
  g_or \s[10].u.u_ct0  (
    .a(\s[10].u.m02 ),
    .b(\s[10].u.m11 ),
    .y(\s[10].u.ct0 )
  );
  g_or \s[10].u.u_ct1  (
    .a(\s[10].u.m12 ),
    .b(\s[10].u.y2 ),
    .y(\s[10].u.ct1 )
  );
  g_or \s[10].u.u_dn  (
    .a(\s[10].u.done ),
    .b(\s[10].u.wq ),
    .y(\s[10].u.dn )
  );
  g_nor \s[10].u.u_dnb  (
    .a(\s[10].u.wm ),
    .b(\s[10].u.done ),
    .y(\s[10].u.dnb )
  );
  g_nor \s[10].u.u_done  (
    .a(\s[10].u.wq ),
    .b(\s[10].u.dnb ),
    .y(\s[10].u.done )
  );
  g_and \s[10].u.u_k0  (
    .a(\s[10].u.t0 ),
    .b(\s[10].u.q0 ),
    .y(\s[10].u.k0 )
  );
  g_or \s[10].u.u_k01  (
    .a(\s[10].u.k0 ),
    .b(\s[10].u.k1 ),
    .y(\s[10].u.k01 )
  );
  g_and \s[10].u.u_k1  (
    .a(\s[10].u.t1 ),
    .b(\s[10].u.q1 ),
    .y(\s[10].u.k1 )
  );
  g_and \s[10].u.u_k2  (
    .a(\s[10].u.t2 ),
    .b(\s[10].u.q2 ),
    .y(\s[10].u.k2 )
  );
  g_or \s[10].u.u_kc  (
    .a(\s[10].u.kc0 ),
    .b(\s[10].u.kc1 ),
    .y(\s[10].u.kc )
  );
  g_and \s[10].u.u_kc0  (
    .a(\s[10].u.cit ),
    .b(\s[10].u.mct ),
    .y(\s[10].u.kc0 )
  );
  g_and \s[10].u.u_kc1  (
    .a(\s[10].u.cif ),
    .b(\s[10].u.mcf ),
    .y(\s[10].u.kc1 )
  );
  g_or \s[10].u.u_ks  (
    .a(\s[10].u.ks0 ),
    .b(\s[10].u.ks1 ),
    .y(\s[10].u.ks )
  );
  g_and \s[10].u.u_ks0  (
    .a(\s[10].u.st ),
    .b(\s[10].u.mst ),
    .y(\s[10].u.ks0 )
  );
  g_and \s[10].u.u_ks1  (
    .a(\s[10].u.sf ),
    .b(\s[10].u.msf ),
    .y(\s[10].u.ks1 )
  );
  g_and \s[10].u.u_m00  (
    .a(\s[10].u.q0 ),
    .b(x0[10]),
    .y(\s[10].u.m00 )
  );
  g_and \s[10].u.u_m01  (
    .a(\s[10].u.q1 ),
    .b(x0[10]),
    .y(\s[10].u.m01 )
  );
  g_and \s[10].u.u_m02  (
    .a(\s[10].u.q2 ),
    .b(x0[10]),
    .y(\s[10].u.m02 )
  );
  g_and \s[10].u.u_m10  (
    .a(\s[10].u.q0 ),
    .b(x1[10]),
    .y(\s[10].u.m10 )
  );
  g_and \s[10].u.u_m11  (
    .a(\s[10].u.q1 ),
    .b(x1[10]),
    .y(\s[10].u.m11 )
  );
  g_and \s[10].u.u_m12  (
    .a(\s[10].u.q2 ),
    .b(x1[10]),
    .y(\s[10].u.m12 )
  );
  g_nor \s[10].u.u_mcf  (
    .a(\s[10].u.cit ),
    .b(\s[10].u.mct ),
    .y(\s[10].u.mcf )
  );
  g_nor \s[10].u.u_mct  (
    .a(\s[10].u.cif ),
    .b(\s[10].u.mcf ),
    .y(\s[10].u.mct )
  );
  g_nor \s[10].u.u_msf  (
    .a(\s[10].u.st ),
    .b(\s[10].u.mst ),
    .y(\s[10].u.msf )
  );
  g_nor \s[10].u.u_mst  (
    .a(\s[10].u.sf ),
    .b(\s[10].u.msf ),
    .y(\s[10].u.mst )
  );
  g_nor4 \s[10].u.u_q0  (
    .a(\s[10].u.t1 ),
    .b(\s[10].u.t2 ),
    .c(\s[10].u.q1 ),
    .d(\s[10].u.q2 ),
    .y(\s[10].u.q0 )
  );
  g_nor4 \s[10].u.u_q1  (
    .a(\s[10].u.t0 ),
    .b(\s[10].u.t2 ),
    .c(\s[10].u.q0 ),
    .d(\s[10].u.q2 ),
    .y(\s[10].u.q1 )
  );
  g_nor4 \s[10].u.u_q2  (
    .a(\s[10].u.t0 ),
    .b(\s[10].u.t1 ),
    .c(\s[10].u.q0 ),
    .d(\s[10].u.q1 ),
    .y(\s[10].u.q2 )
  );
  g_or \s[10].u.u_sf  (
    .a(\s[10].u.sf0 ),
    .b(\s[10].u.sf1 ),
    .y(\s[10].u.sf )
  );
  g_or \s[10].u.u_sf0  (
    .a(\s[10].u.m00 ),
    .b(\s[10].u.m02 ),
    .y(\s[10].u.sf0 )
  );
  g_or \s[10].u.u_sf1  (
    .a(\s[10].u.m11 ),
    .b(\s[10].u.zif ),
    .y(\s[10].u.sf1 )
  );
  g_or \s[10].u.u_st  (
    .a(\s[10].u.st0 ),
    .b(\s[10].u.st1 ),
    .y(\s[10].u.st )
  );
  g_or \s[10].u.u_st0  (
    .a(\s[10].u.m01 ),
    .b(\s[10].u.m10 ),
    .y(\s[10].u.st0 )
  );
  g_or \s[10].u.u_st1  (
    .a(\s[10].u.m12 ),
    .b(\s[10].u.zit ),
    .y(\s[10].u.st1 )
  );
  g_and \s[10].u.u_t0  (
    .a(\s[10].u.tsf ),
    .b(\s[10].u.mcf ),
    .y(\s[10].u.t0 )
  );
  g_or \s[10].u.u_t1  (
    .a(\s[10].u.t1r ),
    .b(\s[10].u.t1b ),
    .y(\s[10].u.t1 )
  );
  g_and \s[10].u.u_t1a  (
    .a(\s[10].u.tst ),
    .b(\s[10].u.mcf ),
    .y(\s[10].u.t1a )
  );
  g_and \s[10].u.u_t1b  (
    .a(\s[10].u.tsf ),
    .b(\s[10].u.mct ),
    .y(\s[10].u.t1b )
  );
  g_or \s[10].u.u_t1r  (
    .a(\s[10].u.t1a ),
    .b(rst),
    .y(\s[10].u.t1r )
  );
  g_and \s[10].u.u_t2  (
    .a(\s[10].u.tst ),
    .b(\s[10].u.mct ),
    .y(\s[10].u.t2 )
  );
  g_nor3 \s[10].u.u_tr  (
    .a(\s[10].u.dnb ),
    .b(\s[10].u.wm ),
    .c(dbl),
    .y(\s[10].u.tr )
  );
  g_and \s[10].u.u_tsf  (
    .a(\s[10].u.msf ),
    .b(\s[10].u.tr ),
    .y(\s[10].u.tsf )
  );
  g_and \s[10].u.u_tst  (
    .a(\s[10].u.mst ),
    .b(\s[10].u.tr ),
    .y(\s[10].u.tst )
  );
  c2 \s[10].u.u_wm  (
    .a(\s[10].u.ks ),
    .b(\s[10].u.kc ),
    .q(\s[10].u.wm )
  );
  g_or \s[10].u.u_wq  (
    .a(\s[10].u.k01 ),
    .b(\s[10].u.k2 ),
    .y(\s[10].u.wq )
  );
  g_and \s[10].u.u_y0  (
    .a(\s[10].u.q0 ),
    .b(dbl),
    .y(\s[10].u.y0 )
  );
  g_and \s[10].u.u_y1  (
    .a(\s[10].u.q1 ),
    .b(dbl),
    .y(\s[10].u.y1 )
  );
  g_and \s[10].u.u_y2  (
    .a(\s[10].u.q2 ),
    .b(dbl),
    .y(\s[10].u.y2 )
  );
  g_or \s[10].u.u_zt  (
    .a(\s[10].u.y1 ),
    .b(\s[10].u.y2 ),
    .y(\s[10].u.zt )
  );
  g_or \s[11].u.u_cf  (
    .a(\s[11].u.cf0 ),
    .b(\s[11].u.cf2 ),
    .y(\s[11].u.cf )
  );
  g_or \s[11].u.u_cf0  (
    .a(\s[11].u.m00 ),
    .b(\s[11].u.m01 ),
    .y(\s[11].u.cf0 )
  );
  g_or \s[11].u.u_cf1  (
    .a(\s[11].u.y0 ),
    .b(\s[11].u.y1 ),
    .y(\s[11].u.cf1 )
  );
  g_or \s[11].u.u_cf2  (
    .a(\s[11].u.m10 ),
    .b(\s[11].u.cf1 ),
    .y(\s[11].u.cf2 )
  );
  g_or \s[11].u.u_ct  (
    .a(\s[11].u.ct0 ),
    .b(\s[11].u.ct1 ),
    .y(\s[11].u.ct )
  );
  g_or \s[11].u.u_ct0  (
    .a(\s[11].u.m02 ),
    .b(\s[11].u.m11 ),
    .y(\s[11].u.ct0 )
  );
  g_or \s[11].u.u_ct1  (
    .a(\s[11].u.m12 ),
    .b(\s[11].u.y2 ),
    .y(\s[11].u.ct1 )
  );
  g_or \s[11].u.u_dn  (
    .a(\s[11].u.done ),
    .b(\s[11].u.wq ),
    .y(\s[11].u.dn )
  );
  g_nor \s[11].u.u_dnb  (
    .a(\s[11].u.wm ),
    .b(\s[11].u.done ),
    .y(\s[11].u.dnb )
  );
  g_nor \s[11].u.u_done  (
    .a(\s[11].u.wq ),
    .b(\s[11].u.dnb ),
    .y(\s[11].u.done )
  );
  g_and \s[11].u.u_k0  (
    .a(\s[11].u.t0 ),
    .b(\s[11].u.q0 ),
    .y(\s[11].u.k0 )
  );
  g_or \s[11].u.u_k01  (
    .a(\s[11].u.k0 ),
    .b(\s[11].u.k1 ),
    .y(\s[11].u.k01 )
  );
  g_and \s[11].u.u_k1  (
    .a(\s[11].u.t1 ),
    .b(\s[11].u.q1 ),
    .y(\s[11].u.k1 )
  );
  g_and \s[11].u.u_k2  (
    .a(\s[11].u.t2 ),
    .b(\s[11].u.q2 ),
    .y(\s[11].u.k2 )
  );
  g_or \s[11].u.u_kc  (
    .a(\s[11].u.kc0 ),
    .b(\s[11].u.kc1 ),
    .y(\s[11].u.kc )
  );
  g_and \s[11].u.u_kc0  (
    .a(\s[10].u.ct ),
    .b(\s[11].u.mct ),
    .y(\s[11].u.kc0 )
  );
  g_and \s[11].u.u_kc1  (
    .a(\s[10].u.cf ),
    .b(\s[11].u.mcf ),
    .y(\s[11].u.kc1 )
  );
  g_or \s[11].u.u_ks  (
    .a(\s[11].u.ks0 ),
    .b(\s[11].u.ks1 ),
    .y(\s[11].u.ks )
  );
  g_and \s[11].u.u_ks0  (
    .a(\s[11].u.st ),
    .b(\s[11].u.mst ),
    .y(\s[11].u.ks0 )
  );
  g_and \s[11].u.u_ks1  (
    .a(\s[11].u.sf ),
    .b(\s[11].u.msf ),
    .y(\s[11].u.ks1 )
  );
  g_and \s[11].u.u_m00  (
    .a(\s[11].u.q0 ),
    .b(x0[11]),
    .y(\s[11].u.m00 )
  );
  g_and \s[11].u.u_m01  (
    .a(\s[11].u.q1 ),
    .b(x0[11]),
    .y(\s[11].u.m01 )
  );
  g_and \s[11].u.u_m02  (
    .a(\s[11].u.q2 ),
    .b(x0[11]),
    .y(\s[11].u.m02 )
  );
  g_and \s[11].u.u_m10  (
    .a(\s[11].u.q0 ),
    .b(x1[11]),
    .y(\s[11].u.m10 )
  );
  g_and \s[11].u.u_m11  (
    .a(\s[11].u.q1 ),
    .b(x1[11]),
    .y(\s[11].u.m11 )
  );
  g_and \s[11].u.u_m12  (
    .a(\s[11].u.q2 ),
    .b(x1[11]),
    .y(\s[11].u.m12 )
  );
  g_nor \s[11].u.u_mcf  (
    .a(\s[10].u.ct ),
    .b(\s[11].u.mct ),
    .y(\s[11].u.mcf )
  );
  g_nor \s[11].u.u_mct  (
    .a(\s[10].u.cf ),
    .b(\s[11].u.mcf ),
    .y(\s[11].u.mct )
  );
  g_nor \s[11].u.u_msf  (
    .a(\s[11].u.st ),
    .b(\s[11].u.mst ),
    .y(\s[11].u.msf )
  );
  g_nor \s[11].u.u_mst  (
    .a(\s[11].u.sf ),
    .b(\s[11].u.msf ),
    .y(\s[11].u.mst )
  );
  g_nor4 \s[11].u.u_q0  (
    .a(\s[11].u.t1 ),
    .b(\s[11].u.t2 ),
    .c(\s[11].u.q1 ),
    .d(\s[11].u.q2 ),
    .y(\s[11].u.q0 )
  );
  g_nor4 \s[11].u.u_q1  (
    .a(\s[11].u.t0 ),
    .b(\s[11].u.t2 ),
    .c(\s[11].u.q0 ),
    .d(\s[11].u.q2 ),
    .y(\s[11].u.q1 )
  );
  g_nor4 \s[11].u.u_q2  (
    .a(\s[11].u.t0 ),
    .b(\s[11].u.t1 ),
    .c(\s[11].u.q0 ),
    .d(\s[11].u.q1 ),
    .y(\s[11].u.q2 )
  );
  g_or \s[11].u.u_sf  (
    .a(\s[11].u.sf0 ),
    .b(\s[11].u.sf1 ),
    .y(\s[11].u.sf )
  );
  g_or \s[11].u.u_sf0  (
    .a(\s[11].u.m00 ),
    .b(\s[11].u.m02 ),
    .y(\s[11].u.sf0 )
  );
  g_or \s[11].u.u_sf1  (
    .a(\s[11].u.m11 ),
    .b(\s[10].u.y0 ),
    .y(\s[11].u.sf1 )
  );
  g_or \s[11].u.u_st  (
    .a(\s[11].u.st0 ),
    .b(\s[11].u.st1 ),
    .y(\s[11].u.st )
  );
  g_or \s[11].u.u_st0  (
    .a(\s[11].u.m01 ),
    .b(\s[11].u.m10 ),
    .y(\s[11].u.st0 )
  );
  g_or \s[11].u.u_st1  (
    .a(\s[11].u.m12 ),
    .b(\s[10].u.zt ),
    .y(\s[11].u.st1 )
  );
  g_and \s[11].u.u_t0  (
    .a(\s[11].u.tsf ),
    .b(\s[11].u.mcf ),
    .y(\s[11].u.t0 )
  );
  g_or \s[11].u.u_t1  (
    .a(\s[11].u.t1r ),
    .b(\s[11].u.t1b ),
    .y(\s[11].u.t1 )
  );
  g_and \s[11].u.u_t1a  (
    .a(\s[11].u.tst ),
    .b(\s[11].u.mcf ),
    .y(\s[11].u.t1a )
  );
  g_and \s[11].u.u_t1b  (
    .a(\s[11].u.tsf ),
    .b(\s[11].u.mct ),
    .y(\s[11].u.t1b )
  );
  g_or \s[11].u.u_t1r  (
    .a(\s[11].u.t1a ),
    .b(rst),
    .y(\s[11].u.t1r )
  );
  g_and \s[11].u.u_t2  (
    .a(\s[11].u.tst ),
    .b(\s[11].u.mct ),
    .y(\s[11].u.t2 )
  );
  g_nor3 \s[11].u.u_tr  (
    .a(\s[11].u.dnb ),
    .b(\s[11].u.wm ),
    .c(dbl),
    .y(\s[11].u.tr )
  );
  g_and \s[11].u.u_tsf  (
    .a(\s[11].u.msf ),
    .b(\s[11].u.tr ),
    .y(\s[11].u.tsf )
  );
  g_and \s[11].u.u_tst  (
    .a(\s[11].u.mst ),
    .b(\s[11].u.tr ),
    .y(\s[11].u.tst )
  );
  c2 \s[11].u.u_wm  (
    .a(\s[11].u.ks ),
    .b(\s[11].u.kc ),
    .q(\s[11].u.wm )
  );
  g_or \s[11].u.u_wq  (
    .a(\s[11].u.k01 ),
    .b(\s[11].u.k2 ),
    .y(\s[11].u.wq )
  );
  g_and \s[11].u.u_y0  (
    .a(\s[11].u.q0 ),
    .b(dbl),
    .y(\s[11].u.y0 )
  );
  g_and \s[11].u.u_y1  (
    .a(\s[11].u.q1 ),
    .b(dbl),
    .y(\s[11].u.y1 )
  );
  g_and \s[11].u.u_y2  (
    .a(\s[11].u.q2 ),
    .b(dbl),
    .y(\s[11].u.y2 )
  );
  g_or \s[11].u.u_zt  (
    .a(\s[11].u.y1 ),
    .b(\s[11].u.y2 ),
    .y(\s[11].u.zt )
  );
  g_or \s[12].u.u_cf  (
    .a(\s[12].u.cf0 ),
    .b(\s[12].u.cf2 ),
    .y(\s[12].u.cf )
  );
  g_or \s[12].u.u_cf0  (
    .a(\s[12].u.m00 ),
    .b(\s[12].u.m01 ),
    .y(\s[12].u.cf0 )
  );
  g_or \s[12].u.u_cf1  (
    .a(\s[12].u.y0 ),
    .b(\s[12].u.y1 ),
    .y(\s[12].u.cf1 )
  );
  g_or \s[12].u.u_cf2  (
    .a(\s[12].u.m10 ),
    .b(\s[12].u.cf1 ),
    .y(\s[12].u.cf2 )
  );
  g_or \s[12].u.u_ct  (
    .a(\s[12].u.ct0 ),
    .b(\s[12].u.ct1 ),
    .y(\s[12].u.ct )
  );
  g_or \s[12].u.u_ct0  (
    .a(\s[12].u.m02 ),
    .b(\s[12].u.m11 ),
    .y(\s[12].u.ct0 )
  );
  g_or \s[12].u.u_ct1  (
    .a(\s[12].u.m12 ),
    .b(\s[12].u.y2 ),
    .y(\s[12].u.ct1 )
  );
  g_or \s[12].u.u_dn  (
    .a(\s[12].u.done ),
    .b(\s[12].u.wq ),
    .y(\s[12].u.dn )
  );
  g_nor \s[12].u.u_dnb  (
    .a(\s[12].u.wm ),
    .b(\s[12].u.done ),
    .y(\s[12].u.dnb )
  );
  g_nor \s[12].u.u_done  (
    .a(\s[12].u.wq ),
    .b(\s[12].u.dnb ),
    .y(\s[12].u.done )
  );
  g_and \s[12].u.u_k0  (
    .a(\s[12].u.t0 ),
    .b(\s[12].u.q0 ),
    .y(\s[12].u.k0 )
  );
  g_or \s[12].u.u_k01  (
    .a(\s[12].u.k0 ),
    .b(\s[12].u.k1 ),
    .y(\s[12].u.k01 )
  );
  g_and \s[12].u.u_k1  (
    .a(\s[12].u.t1 ),
    .b(\s[12].u.q1 ),
    .y(\s[12].u.k1 )
  );
  g_and \s[12].u.u_k2  (
    .a(\s[12].u.t2 ),
    .b(\s[12].u.q2 ),
    .y(\s[12].u.k2 )
  );
  g_or \s[12].u.u_kc  (
    .a(\s[12].u.kc0 ),
    .b(\s[12].u.kc1 ),
    .y(\s[12].u.kc )
  );
  g_and \s[12].u.u_kc0  (
    .a(\s[11].u.ct ),
    .b(\s[12].u.mct ),
    .y(\s[12].u.kc0 )
  );
  g_and \s[12].u.u_kc1  (
    .a(\s[11].u.cf ),
    .b(\s[12].u.mcf ),
    .y(\s[12].u.kc1 )
  );
  g_or \s[12].u.u_ks  (
    .a(\s[12].u.ks0 ),
    .b(\s[12].u.ks1 ),
    .y(\s[12].u.ks )
  );
  g_and \s[12].u.u_ks0  (
    .a(\s[12].u.st ),
    .b(\s[12].u.mst ),
    .y(\s[12].u.ks0 )
  );
  g_and \s[12].u.u_ks1  (
    .a(\s[12].u.sf ),
    .b(\s[12].u.msf ),
    .y(\s[12].u.ks1 )
  );
  g_and \s[12].u.u_m00  (
    .a(\s[12].u.q0 ),
    .b(x0[12]),
    .y(\s[12].u.m00 )
  );
  g_and \s[12].u.u_m01  (
    .a(\s[12].u.q1 ),
    .b(x0[12]),
    .y(\s[12].u.m01 )
  );
  g_and \s[12].u.u_m02  (
    .a(\s[12].u.q2 ),
    .b(x0[12]),
    .y(\s[12].u.m02 )
  );
  g_and \s[12].u.u_m10  (
    .a(\s[12].u.q0 ),
    .b(x1[12]),
    .y(\s[12].u.m10 )
  );
  g_and \s[12].u.u_m11  (
    .a(\s[12].u.q1 ),
    .b(x1[12]),
    .y(\s[12].u.m11 )
  );
  g_and \s[12].u.u_m12  (
    .a(\s[12].u.q2 ),
    .b(x1[12]),
    .y(\s[12].u.m12 )
  );
  g_nor \s[12].u.u_mcf  (
    .a(\s[11].u.ct ),
    .b(\s[12].u.mct ),
    .y(\s[12].u.mcf )
  );
  g_nor \s[12].u.u_mct  (
    .a(\s[11].u.cf ),
    .b(\s[12].u.mcf ),
    .y(\s[12].u.mct )
  );
  g_nor \s[12].u.u_msf  (
    .a(\s[12].u.st ),
    .b(\s[12].u.mst ),
    .y(\s[12].u.msf )
  );
  g_nor \s[12].u.u_mst  (
    .a(\s[12].u.sf ),
    .b(\s[12].u.msf ),
    .y(\s[12].u.mst )
  );
  g_nor4 \s[12].u.u_q0  (
    .a(\s[12].u.t1 ),
    .b(\s[12].u.t2 ),
    .c(\s[12].u.q1 ),
    .d(\s[12].u.q2 ),
    .y(\s[12].u.q0 )
  );
  g_nor4 \s[12].u.u_q1  (
    .a(\s[12].u.t0 ),
    .b(\s[12].u.t2 ),
    .c(\s[12].u.q0 ),
    .d(\s[12].u.q2 ),
    .y(\s[12].u.q1 )
  );
  g_nor4 \s[12].u.u_q2  (
    .a(\s[12].u.t0 ),
    .b(\s[12].u.t1 ),
    .c(\s[12].u.q0 ),
    .d(\s[12].u.q1 ),
    .y(\s[12].u.q2 )
  );
  g_or \s[12].u.u_sf  (
    .a(\s[12].u.sf0 ),
    .b(\s[12].u.sf1 ),
    .y(\s[12].u.sf )
  );
  g_or \s[12].u.u_sf0  (
    .a(\s[12].u.m00 ),
    .b(\s[12].u.m02 ),
    .y(\s[12].u.sf0 )
  );
  g_or \s[12].u.u_sf1  (
    .a(\s[12].u.m11 ),
    .b(\s[11].u.y0 ),
    .y(\s[12].u.sf1 )
  );
  g_or \s[12].u.u_st  (
    .a(\s[12].u.st0 ),
    .b(\s[12].u.st1 ),
    .y(\s[12].u.st )
  );
  g_or \s[12].u.u_st0  (
    .a(\s[12].u.m01 ),
    .b(\s[12].u.m10 ),
    .y(\s[12].u.st0 )
  );
  g_or \s[12].u.u_st1  (
    .a(\s[12].u.m12 ),
    .b(\s[11].u.zt ),
    .y(\s[12].u.st1 )
  );
  g_and \s[12].u.u_t0  (
    .a(\s[12].u.tsf ),
    .b(\s[12].u.mcf ),
    .y(\s[12].u.t0 )
  );
  g_or \s[12].u.u_t1  (
    .a(\s[12].u.t1r ),
    .b(\s[12].u.t1b ),
    .y(\s[12].u.t1 )
  );
  g_and \s[12].u.u_t1a  (
    .a(\s[12].u.tst ),
    .b(\s[12].u.mcf ),
    .y(\s[12].u.t1a )
  );
  g_and \s[12].u.u_t1b  (
    .a(\s[12].u.tsf ),
    .b(\s[12].u.mct ),
    .y(\s[12].u.t1b )
  );
  g_or \s[12].u.u_t1r  (
    .a(\s[12].u.t1a ),
    .b(rst),
    .y(\s[12].u.t1r )
  );
  g_and \s[12].u.u_t2  (
    .a(\s[12].u.tst ),
    .b(\s[12].u.mct ),
    .y(\s[12].u.t2 )
  );
  g_nor3 \s[12].u.u_tr  (
    .a(\s[12].u.dnb ),
    .b(\s[12].u.wm ),
    .c(dbl),
    .y(\s[12].u.tr )
  );
  g_and \s[12].u.u_tsf  (
    .a(\s[12].u.msf ),
    .b(\s[12].u.tr ),
    .y(\s[12].u.tsf )
  );
  g_and \s[12].u.u_tst  (
    .a(\s[12].u.mst ),
    .b(\s[12].u.tr ),
    .y(\s[12].u.tst )
  );
  c2 \s[12].u.u_wm  (
    .a(\s[12].u.ks ),
    .b(\s[12].u.kc ),
    .q(\s[12].u.wm )
  );
  g_or \s[12].u.u_wq  (
    .a(\s[12].u.k01 ),
    .b(\s[12].u.k2 ),
    .y(\s[12].u.wq )
  );
  g_and \s[12].u.u_y0  (
    .a(\s[12].u.q0 ),
    .b(dbl),
    .y(\s[12].u.y0 )
  );
  g_and \s[12].u.u_y1  (
    .a(\s[12].u.q1 ),
    .b(dbl),
    .y(\s[12].u.y1 )
  );
  g_and \s[12].u.u_y2  (
    .a(\s[12].u.q2 ),
    .b(dbl),
    .y(\s[12].u.y2 )
  );
  g_or \s[12].u.u_zt  (
    .a(\s[12].u.y1 ),
    .b(\s[12].u.y2 ),
    .y(\s[12].u.zt )
  );
  g_or \s[13].u.u_cf  (
    .a(\s[13].u.cf0 ),
    .b(\s[13].u.cf2 ),
    .y(\s[13].u.cf )
  );
  g_or \s[13].u.u_cf0  (
    .a(\s[13].u.m00 ),
    .b(\s[13].u.m01 ),
    .y(\s[13].u.cf0 )
  );
  g_or \s[13].u.u_cf1  (
    .a(\s[13].u.y0 ),
    .b(\s[13].u.y1 ),
    .y(\s[13].u.cf1 )
  );
  g_or \s[13].u.u_cf2  (
    .a(\s[13].u.m10 ),
    .b(\s[13].u.cf1 ),
    .y(\s[13].u.cf2 )
  );
  g_or \s[13].u.u_ct  (
    .a(\s[13].u.ct0 ),
    .b(\s[13].u.ct1 ),
    .y(\s[13].u.ct )
  );
  g_or \s[13].u.u_ct0  (
    .a(\s[13].u.m02 ),
    .b(\s[13].u.m11 ),
    .y(\s[13].u.ct0 )
  );
  g_or \s[13].u.u_ct1  (
    .a(\s[13].u.m12 ),
    .b(\s[13].u.y2 ),
    .y(\s[13].u.ct1 )
  );
  g_or \s[13].u.u_dn  (
    .a(\s[13].u.done ),
    .b(\s[13].u.wq ),
    .y(\s[13].u.dn )
  );
  g_nor \s[13].u.u_dnb  (
    .a(\s[13].u.wm ),
    .b(\s[13].u.done ),
    .y(\s[13].u.dnb )
  );
  g_nor \s[13].u.u_done  (
    .a(\s[13].u.wq ),
    .b(\s[13].u.dnb ),
    .y(\s[13].u.done )
  );
  g_and \s[13].u.u_k0  (
    .a(\s[13].u.t0 ),
    .b(\s[13].u.q0 ),
    .y(\s[13].u.k0 )
  );
  g_or \s[13].u.u_k01  (
    .a(\s[13].u.k0 ),
    .b(\s[13].u.k1 ),
    .y(\s[13].u.k01 )
  );
  g_and \s[13].u.u_k1  (
    .a(\s[13].u.t1 ),
    .b(\s[13].u.q1 ),
    .y(\s[13].u.k1 )
  );
  g_and \s[13].u.u_k2  (
    .a(\s[13].u.t2 ),
    .b(\s[13].u.q2 ),
    .y(\s[13].u.k2 )
  );
  g_or \s[13].u.u_kc  (
    .a(\s[13].u.kc0 ),
    .b(\s[13].u.kc1 ),
    .y(\s[13].u.kc )
  );
  g_and \s[13].u.u_kc0  (
    .a(\s[12].u.ct ),
    .b(\s[13].u.mct ),
    .y(\s[13].u.kc0 )
  );
  g_and \s[13].u.u_kc1  (
    .a(\s[12].u.cf ),
    .b(\s[13].u.mcf ),
    .y(\s[13].u.kc1 )
  );
  g_or \s[13].u.u_ks  (
    .a(\s[13].u.ks0 ),
    .b(\s[13].u.ks1 ),
    .y(\s[13].u.ks )
  );
  g_and \s[13].u.u_ks0  (
    .a(\s[13].u.st ),
    .b(\s[13].u.mst ),
    .y(\s[13].u.ks0 )
  );
  g_and \s[13].u.u_ks1  (
    .a(\s[13].u.sf ),
    .b(\s[13].u.msf ),
    .y(\s[13].u.ks1 )
  );
  g_and \s[13].u.u_m00  (
    .a(\s[13].u.q0 ),
    .b(x0[13]),
    .y(\s[13].u.m00 )
  );
  g_and \s[13].u.u_m01  (
    .a(\s[13].u.q1 ),
    .b(x0[13]),
    .y(\s[13].u.m01 )
  );
  g_and \s[13].u.u_m02  (
    .a(\s[13].u.q2 ),
    .b(x0[13]),
    .y(\s[13].u.m02 )
  );
  g_and \s[13].u.u_m10  (
    .a(\s[13].u.q0 ),
    .b(x1[13]),
    .y(\s[13].u.m10 )
  );
  g_and \s[13].u.u_m11  (
    .a(\s[13].u.q1 ),
    .b(x1[13]),
    .y(\s[13].u.m11 )
  );
  g_and \s[13].u.u_m12  (
    .a(\s[13].u.q2 ),
    .b(x1[13]),
    .y(\s[13].u.m12 )
  );
  g_nor \s[13].u.u_mcf  (
    .a(\s[12].u.ct ),
    .b(\s[13].u.mct ),
    .y(\s[13].u.mcf )
  );
  g_nor \s[13].u.u_mct  (
    .a(\s[12].u.cf ),
    .b(\s[13].u.mcf ),
    .y(\s[13].u.mct )
  );
  g_nor \s[13].u.u_msf  (
    .a(\s[13].u.st ),
    .b(\s[13].u.mst ),
    .y(\s[13].u.msf )
  );
  g_nor \s[13].u.u_mst  (
    .a(\s[13].u.sf ),
    .b(\s[13].u.msf ),
    .y(\s[13].u.mst )
  );
  g_nor4 \s[13].u.u_q0  (
    .a(\s[13].u.t1 ),
    .b(\s[13].u.t2 ),
    .c(\s[13].u.q1 ),
    .d(\s[13].u.q2 ),
    .y(\s[13].u.q0 )
  );
  g_nor4 \s[13].u.u_q1  (
    .a(\s[13].u.t0 ),
    .b(\s[13].u.t2 ),
    .c(\s[13].u.q0 ),
    .d(\s[13].u.q2 ),
    .y(\s[13].u.q1 )
  );
  g_nor4 \s[13].u.u_q2  (
    .a(\s[13].u.t0 ),
    .b(\s[13].u.t1 ),
    .c(\s[13].u.q0 ),
    .d(\s[13].u.q1 ),
    .y(\s[13].u.q2 )
  );
  g_or \s[13].u.u_sf  (
    .a(\s[13].u.sf0 ),
    .b(\s[13].u.sf1 ),
    .y(\s[13].u.sf )
  );
  g_or \s[13].u.u_sf0  (
    .a(\s[13].u.m00 ),
    .b(\s[13].u.m02 ),
    .y(\s[13].u.sf0 )
  );
  g_or \s[13].u.u_sf1  (
    .a(\s[13].u.m11 ),
    .b(\s[12].u.y0 ),
    .y(\s[13].u.sf1 )
  );
  g_or \s[13].u.u_st  (
    .a(\s[13].u.st0 ),
    .b(\s[13].u.st1 ),
    .y(\s[13].u.st )
  );
  g_or \s[13].u.u_st0  (
    .a(\s[13].u.m01 ),
    .b(\s[13].u.m10 ),
    .y(\s[13].u.st0 )
  );
  g_or \s[13].u.u_st1  (
    .a(\s[13].u.m12 ),
    .b(\s[12].u.zt ),
    .y(\s[13].u.st1 )
  );
  g_and \s[13].u.u_t0  (
    .a(\s[13].u.tsf ),
    .b(\s[13].u.mcf ),
    .y(\s[13].u.t0 )
  );
  g_or \s[13].u.u_t1  (
    .a(\s[13].u.t1r ),
    .b(\s[13].u.t1b ),
    .y(\s[13].u.t1 )
  );
  g_and \s[13].u.u_t1a  (
    .a(\s[13].u.tst ),
    .b(\s[13].u.mcf ),
    .y(\s[13].u.t1a )
  );
  g_and \s[13].u.u_t1b  (
    .a(\s[13].u.tsf ),
    .b(\s[13].u.mct ),
    .y(\s[13].u.t1b )
  );
  g_or \s[13].u.u_t1r  (
    .a(\s[13].u.t1a ),
    .b(rst),
    .y(\s[13].u.t1r )
  );
  g_and \s[13].u.u_t2  (
    .a(\s[13].u.tst ),
    .b(\s[13].u.mct ),
    .y(\s[13].u.t2 )
  );
  g_nor3 \s[13].u.u_tr  (
    .a(\s[13].u.dnb ),
    .b(\s[13].u.wm ),
    .c(dbl),
    .y(\s[13].u.tr )
  );
  g_and \s[13].u.u_tsf  (
    .a(\s[13].u.msf ),
    .b(\s[13].u.tr ),
    .y(\s[13].u.tsf )
  );
  g_and \s[13].u.u_tst  (
    .a(\s[13].u.mst ),
    .b(\s[13].u.tr ),
    .y(\s[13].u.tst )
  );
  c2 \s[13].u.u_wm  (
    .a(\s[13].u.ks ),
    .b(\s[13].u.kc ),
    .q(\s[13].u.wm )
  );
  g_or \s[13].u.u_wq  (
    .a(\s[13].u.k01 ),
    .b(\s[13].u.k2 ),
    .y(\s[13].u.wq )
  );
  g_and \s[13].u.u_y0  (
    .a(\s[13].u.q0 ),
    .b(dbl),
    .y(\s[13].u.y0 )
  );
  g_and \s[13].u.u_y1  (
    .a(\s[13].u.q1 ),
    .b(dbl),
    .y(\s[13].u.y1 )
  );
  g_and \s[13].u.u_y2  (
    .a(\s[13].u.q2 ),
    .b(dbl),
    .y(\s[13].u.y2 )
  );
  g_or \s[13].u.u_zt  (
    .a(\s[13].u.y1 ),
    .b(\s[13].u.y2 ),
    .y(\s[13].u.zt )
  );
  g_or \s[14].u.u_cf  (
    .a(\s[14].u.cf0 ),
    .b(\s[14].u.cf2 ),
    .y(\s[14].u.cf )
  );
  g_or \s[14].u.u_cf0  (
    .a(\s[14].u.m00 ),
    .b(\s[14].u.m01 ),
    .y(\s[14].u.cf0 )
  );
  g_or \s[14].u.u_cf1  (
    .a(\s[14].u.y0 ),
    .b(\s[14].u.y1 ),
    .y(\s[14].u.cf1 )
  );
  g_or \s[14].u.u_cf2  (
    .a(\s[14].u.m10 ),
    .b(\s[14].u.cf1 ),
    .y(\s[14].u.cf2 )
  );
  g_or \s[14].u.u_ct  (
    .a(\s[14].u.ct0 ),
    .b(\s[14].u.ct1 ),
    .y(\s[14].u.ct )
  );
  g_or \s[14].u.u_ct0  (
    .a(\s[14].u.m02 ),
    .b(\s[14].u.m11 ),
    .y(\s[14].u.ct0 )
  );
  g_or \s[14].u.u_ct1  (
    .a(\s[14].u.m12 ),
    .b(\s[14].u.y2 ),
    .y(\s[14].u.ct1 )
  );
  g_or \s[14].u.u_dn  (
    .a(\s[14].u.done ),
    .b(\s[14].u.wq ),
    .y(\s[14].u.dn )
  );
  g_nor \s[14].u.u_dnb  (
    .a(\s[14].u.wm ),
    .b(\s[14].u.done ),
    .y(\s[14].u.dnb )
  );
  g_nor \s[14].u.u_done  (
    .a(\s[14].u.wq ),
    .b(\s[14].u.dnb ),
    .y(\s[14].u.done )
  );
  g_and \s[14].u.u_k0  (
    .a(\s[14].u.t0 ),
    .b(\s[14].u.q0 ),
    .y(\s[14].u.k0 )
  );
  g_or \s[14].u.u_k01  (
    .a(\s[14].u.k0 ),
    .b(\s[14].u.k1 ),
    .y(\s[14].u.k01 )
  );
  g_and \s[14].u.u_k1  (
    .a(\s[14].u.t1 ),
    .b(\s[14].u.q1 ),
    .y(\s[14].u.k1 )
  );
  g_and \s[14].u.u_k2  (
    .a(\s[14].u.t2 ),
    .b(\s[14].u.q2 ),
    .y(\s[14].u.k2 )
  );
  g_or \s[14].u.u_kc  (
    .a(\s[14].u.kc0 ),
    .b(\s[14].u.kc1 ),
    .y(\s[14].u.kc )
  );
  g_and \s[14].u.u_kc0  (
    .a(\s[13].u.ct ),
    .b(\s[14].u.mct ),
    .y(\s[14].u.kc0 )
  );
  g_and \s[14].u.u_kc1  (
    .a(\s[13].u.cf ),
    .b(\s[14].u.mcf ),
    .y(\s[14].u.kc1 )
  );
  g_or \s[14].u.u_ks  (
    .a(\s[14].u.ks0 ),
    .b(\s[14].u.ks1 ),
    .y(\s[14].u.ks )
  );
  g_and \s[14].u.u_ks0  (
    .a(\s[14].u.st ),
    .b(\s[14].u.mst ),
    .y(\s[14].u.ks0 )
  );
  g_and \s[14].u.u_ks1  (
    .a(\s[14].u.sf ),
    .b(\s[14].u.msf ),
    .y(\s[14].u.ks1 )
  );
  g_and \s[14].u.u_m00  (
    .a(\s[14].u.q0 ),
    .b(x0[14]),
    .y(\s[14].u.m00 )
  );
  g_and \s[14].u.u_m01  (
    .a(\s[14].u.q1 ),
    .b(x0[14]),
    .y(\s[14].u.m01 )
  );
  g_and \s[14].u.u_m02  (
    .a(\s[14].u.q2 ),
    .b(x0[14]),
    .y(\s[14].u.m02 )
  );
  g_and \s[14].u.u_m10  (
    .a(\s[14].u.q0 ),
    .b(x1[14]),
    .y(\s[14].u.m10 )
  );
  g_and \s[14].u.u_m11  (
    .a(\s[14].u.q1 ),
    .b(x1[14]),
    .y(\s[14].u.m11 )
  );
  g_and \s[14].u.u_m12  (
    .a(\s[14].u.q2 ),
    .b(x1[14]),
    .y(\s[14].u.m12 )
  );
  g_nor \s[14].u.u_mcf  (
    .a(\s[13].u.ct ),
    .b(\s[14].u.mct ),
    .y(\s[14].u.mcf )
  );
  g_nor \s[14].u.u_mct  (
    .a(\s[13].u.cf ),
    .b(\s[14].u.mcf ),
    .y(\s[14].u.mct )
  );
  g_nor \s[14].u.u_msf  (
    .a(\s[14].u.st ),
    .b(\s[14].u.mst ),
    .y(\s[14].u.msf )
  );
  g_nor \s[14].u.u_mst  (
    .a(\s[14].u.sf ),
    .b(\s[14].u.msf ),
    .y(\s[14].u.mst )
  );
  g_nor4 \s[14].u.u_q0  (
    .a(\s[14].u.t1 ),
    .b(\s[14].u.t2 ),
    .c(\s[14].u.q1 ),
    .d(\s[14].u.q2 ),
    .y(\s[14].u.q0 )
  );
  g_nor4 \s[14].u.u_q1  (
    .a(\s[14].u.t0 ),
    .b(\s[14].u.t2 ),
    .c(\s[14].u.q0 ),
    .d(\s[14].u.q2 ),
    .y(\s[14].u.q1 )
  );
  g_nor4 \s[14].u.u_q2  (
    .a(\s[14].u.t0 ),
    .b(\s[14].u.t1 ),
    .c(\s[14].u.q0 ),
    .d(\s[14].u.q1 ),
    .y(\s[14].u.q2 )
  );
  g_or \s[14].u.u_sf  (
    .a(\s[14].u.sf0 ),
    .b(\s[14].u.sf1 ),
    .y(\s[14].u.sf )
  );
  g_or \s[14].u.u_sf0  (
    .a(\s[14].u.m00 ),
    .b(\s[14].u.m02 ),
    .y(\s[14].u.sf0 )
  );
  g_or \s[14].u.u_sf1  (
    .a(\s[14].u.m11 ),
    .b(\s[13].u.y0 ),
    .y(\s[14].u.sf1 )
  );
  g_or \s[14].u.u_st  (
    .a(\s[14].u.st0 ),
    .b(\s[14].u.st1 ),
    .y(\s[14].u.st )
  );
  g_or \s[14].u.u_st0  (
    .a(\s[14].u.m01 ),
    .b(\s[14].u.m10 ),
    .y(\s[14].u.st0 )
  );
  g_or \s[14].u.u_st1  (
    .a(\s[14].u.m12 ),
    .b(\s[13].u.zt ),
    .y(\s[14].u.st1 )
  );
  g_and \s[14].u.u_t0  (
    .a(\s[14].u.tsf ),
    .b(\s[14].u.mcf ),
    .y(\s[14].u.t0 )
  );
  g_or \s[14].u.u_t1  (
    .a(\s[14].u.t1r ),
    .b(\s[14].u.t1b ),
    .y(\s[14].u.t1 )
  );
  g_and \s[14].u.u_t1a  (
    .a(\s[14].u.tst ),
    .b(\s[14].u.mcf ),
    .y(\s[14].u.t1a )
  );
  g_and \s[14].u.u_t1b  (
    .a(\s[14].u.tsf ),
    .b(\s[14].u.mct ),
    .y(\s[14].u.t1b )
  );
  g_or \s[14].u.u_t1r  (
    .a(\s[14].u.t1a ),
    .b(rst),
    .y(\s[14].u.t1r )
  );
  g_and \s[14].u.u_t2  (
    .a(\s[14].u.tst ),
    .b(\s[14].u.mct ),
    .y(\s[14].u.t2 )
  );
  g_nor3 \s[14].u.u_tr  (
    .a(\s[14].u.dnb ),
    .b(\s[14].u.wm ),
    .c(dbl),
    .y(\s[14].u.tr )
  );
  g_and \s[14].u.u_tsf  (
    .a(\s[14].u.msf ),
    .b(\s[14].u.tr ),
    .y(\s[14].u.tsf )
  );
  g_and \s[14].u.u_tst  (
    .a(\s[14].u.mst ),
    .b(\s[14].u.tr ),
    .y(\s[14].u.tst )
  );
  c2 \s[14].u.u_wm  (
    .a(\s[14].u.ks ),
    .b(\s[14].u.kc ),
    .q(\s[14].u.wm )
  );
  g_or \s[14].u.u_wq  (
    .a(\s[14].u.k01 ),
    .b(\s[14].u.k2 ),
    .y(\s[14].u.wq )
  );
  g_and \s[14].u.u_y0  (
    .a(\s[14].u.q0 ),
    .b(dbl),
    .y(\s[14].u.y0 )
  );
  g_and \s[14].u.u_y1  (
    .a(\s[14].u.q1 ),
    .b(dbl),
    .y(\s[14].u.y1 )
  );
  g_and \s[14].u.u_y2  (
    .a(\s[14].u.q2 ),
    .b(dbl),
    .y(\s[14].u.y2 )
  );
  g_or \s[14].u.u_zt  (
    .a(\s[14].u.y1 ),
    .b(\s[14].u.y2 ),
    .y(\s[14].u.zt )
  );
  g_or \s[15].u.u_cf  (
    .a(\s[15].u.cf0 ),
    .b(\s[15].u.cf2 ),
    .y(\s[15].u.cf )
  );
  g_or \s[15].u.u_cf0  (
    .a(\s[15].u.m00 ),
    .b(\s[15].u.m01 ),
    .y(\s[15].u.cf0 )
  );
  g_or \s[15].u.u_cf1  (
    .a(\s[15].u.y0 ),
    .b(\s[15].u.y1 ),
    .y(\s[15].u.cf1 )
  );
  g_or \s[15].u.u_cf2  (
    .a(\s[15].u.m10 ),
    .b(\s[15].u.cf1 ),
    .y(\s[15].u.cf2 )
  );
  g_or \s[15].u.u_ct  (
    .a(\s[15].u.ct0 ),
    .b(\s[15].u.ct1 ),
    .y(\s[15].u.ct )
  );
  g_or \s[15].u.u_ct0  (
    .a(\s[15].u.m02 ),
    .b(\s[15].u.m11 ),
    .y(\s[15].u.ct0 )
  );
  g_or \s[15].u.u_ct1  (
    .a(\s[15].u.m12 ),
    .b(\s[15].u.y2 ),
    .y(\s[15].u.ct1 )
  );
  g_or \s[15].u.u_dn  (
    .a(\s[15].u.done ),
    .b(\s[15].u.wq ),
    .y(\s[15].u.dn )
  );
  g_nor \s[15].u.u_dnb  (
    .a(\s[15].u.wm ),
    .b(\s[15].u.done ),
    .y(\s[15].u.dnb )
  );
  g_nor \s[15].u.u_done  (
    .a(\s[15].u.wq ),
    .b(\s[15].u.dnb ),
    .y(\s[15].u.done )
  );
  g_and \s[15].u.u_k0  (
    .a(\s[15].u.t0 ),
    .b(\s[15].u.q0 ),
    .y(\s[15].u.k0 )
  );
  g_or \s[15].u.u_k01  (
    .a(\s[15].u.k0 ),
    .b(\s[15].u.k1 ),
    .y(\s[15].u.k01 )
  );
  g_and \s[15].u.u_k1  (
    .a(\s[15].u.t1 ),
    .b(\s[15].u.q1 ),
    .y(\s[15].u.k1 )
  );
  g_and \s[15].u.u_k2  (
    .a(\s[15].u.t2 ),
    .b(\s[15].u.q2 ),
    .y(\s[15].u.k2 )
  );
  g_or \s[15].u.u_kc  (
    .a(\s[15].u.kc0 ),
    .b(\s[15].u.kc1 ),
    .y(\s[15].u.kc )
  );
  g_and \s[15].u.u_kc0  (
    .a(\s[14].u.ct ),
    .b(\s[15].u.mct ),
    .y(\s[15].u.kc0 )
  );
  g_and \s[15].u.u_kc1  (
    .a(\s[14].u.cf ),
    .b(\s[15].u.mcf ),
    .y(\s[15].u.kc1 )
  );
  g_or \s[15].u.u_ks  (
    .a(\s[15].u.ks0 ),
    .b(\s[15].u.ks1 ),
    .y(\s[15].u.ks )
  );
  g_and \s[15].u.u_ks0  (
    .a(\s[15].u.st ),
    .b(\s[15].u.mst ),
    .y(\s[15].u.ks0 )
  );
  g_and \s[15].u.u_ks1  (
    .a(\s[15].u.sf ),
    .b(\s[15].u.msf ),
    .y(\s[15].u.ks1 )
  );
  g_and \s[15].u.u_m00  (
    .a(\s[15].u.q0 ),
    .b(x0[15]),
    .y(\s[15].u.m00 )
  );
  g_and \s[15].u.u_m01  (
    .a(\s[15].u.q1 ),
    .b(x0[15]),
    .y(\s[15].u.m01 )
  );
  g_and \s[15].u.u_m02  (
    .a(\s[15].u.q2 ),
    .b(x0[15]),
    .y(\s[15].u.m02 )
  );
  g_and \s[15].u.u_m10  (
    .a(\s[15].u.q0 ),
    .b(x1[15]),
    .y(\s[15].u.m10 )
  );
  g_and \s[15].u.u_m11  (
    .a(\s[15].u.q1 ),
    .b(x1[15]),
    .y(\s[15].u.m11 )
  );
  g_and \s[15].u.u_m12  (
    .a(\s[15].u.q2 ),
    .b(x1[15]),
    .y(\s[15].u.m12 )
  );
  g_nor \s[15].u.u_mcf  (
    .a(\s[14].u.ct ),
    .b(\s[15].u.mct ),
    .y(\s[15].u.mcf )
  );
  g_nor \s[15].u.u_mct  (
    .a(\s[14].u.cf ),
    .b(\s[15].u.mcf ),
    .y(\s[15].u.mct )
  );
  g_nor \s[15].u.u_msf  (
    .a(\s[15].u.st ),
    .b(\s[15].u.mst ),
    .y(\s[15].u.msf )
  );
  g_nor \s[15].u.u_mst  (
    .a(\s[15].u.sf ),
    .b(\s[15].u.msf ),
    .y(\s[15].u.mst )
  );
  g_nor4 \s[15].u.u_q0  (
    .a(\s[15].u.t1 ),
    .b(\s[15].u.t2 ),
    .c(\s[15].u.q1 ),
    .d(\s[15].u.q2 ),
    .y(\s[15].u.q0 )
  );
  g_nor4 \s[15].u.u_q1  (
    .a(\s[15].u.t0 ),
    .b(\s[15].u.t2 ),
    .c(\s[15].u.q0 ),
    .d(\s[15].u.q2 ),
    .y(\s[15].u.q1 )
  );
  g_nor4 \s[15].u.u_q2  (
    .a(\s[15].u.t0 ),
    .b(\s[15].u.t1 ),
    .c(\s[15].u.q0 ),
    .d(\s[15].u.q1 ),
    .y(\s[15].u.q2 )
  );
  g_or \s[15].u.u_sf  (
    .a(\s[15].u.sf0 ),
    .b(\s[15].u.sf1 ),
    .y(\s[15].u.sf )
  );
  g_or \s[15].u.u_sf0  (
    .a(\s[15].u.m00 ),
    .b(\s[15].u.m02 ),
    .y(\s[15].u.sf0 )
  );
  g_or \s[15].u.u_sf1  (
    .a(\s[15].u.m11 ),
    .b(\s[14].u.y0 ),
    .y(\s[15].u.sf1 )
  );
  g_or \s[15].u.u_st  (
    .a(\s[15].u.st0 ),
    .b(\s[15].u.st1 ),
    .y(\s[15].u.st )
  );
  g_or \s[15].u.u_st0  (
    .a(\s[15].u.m01 ),
    .b(\s[15].u.m10 ),
    .y(\s[15].u.st0 )
  );
  g_or \s[15].u.u_st1  (
    .a(\s[15].u.m12 ),
    .b(\s[14].u.zt ),
    .y(\s[15].u.st1 )
  );
  g_and \s[15].u.u_t0  (
    .a(\s[15].u.tsf ),
    .b(\s[15].u.mcf ),
    .y(\s[15].u.t0 )
  );
  g_or \s[15].u.u_t1  (
    .a(\s[15].u.t1r ),
    .b(\s[15].u.t1b ),
    .y(\s[15].u.t1 )
  );
  g_and \s[15].u.u_t1a  (
    .a(\s[15].u.tst ),
    .b(\s[15].u.mcf ),
    .y(\s[15].u.t1a )
  );
  g_and \s[15].u.u_t1b  (
    .a(\s[15].u.tsf ),
    .b(\s[15].u.mct ),
    .y(\s[15].u.t1b )
  );
  g_or \s[15].u.u_t1r  (
    .a(\s[15].u.t1a ),
    .b(rst),
    .y(\s[15].u.t1r )
  );
  g_and \s[15].u.u_t2  (
    .a(\s[15].u.tst ),
    .b(\s[15].u.mct ),
    .y(\s[15].u.t2 )
  );
  g_nor3 \s[15].u.u_tr  (
    .a(\s[15].u.dnb ),
    .b(\s[15].u.wm ),
    .c(dbl),
    .y(\s[15].u.tr )
  );
  g_and \s[15].u.u_tsf  (
    .a(\s[15].u.msf ),
    .b(\s[15].u.tr ),
    .y(\s[15].u.tsf )
  );
  g_and \s[15].u.u_tst  (
    .a(\s[15].u.mst ),
    .b(\s[15].u.tr ),
    .y(\s[15].u.tst )
  );
  c2 \s[15].u.u_wm  (
    .a(\s[15].u.ks ),
    .b(\s[15].u.kc ),
    .q(\s[15].u.wm )
  );
  g_or \s[15].u.u_wq  (
    .a(\s[15].u.k01 ),
    .b(\s[15].u.k2 ),
    .y(\s[15].u.wq )
  );
  g_and \s[15].u.u_y0  (
    .a(\s[15].u.q0 ),
    .b(dbl),
    .y(\s[15].u.y0 )
  );
  g_and \s[15].u.u_y1  (
    .a(\s[15].u.q1 ),
    .b(dbl),
    .y(\s[15].u.y1 )
  );
  g_and \s[15].u.u_y2  (
    .a(\s[15].u.q2 ),
    .b(dbl),
    .y(\s[15].u.y2 )
  );
  g_or \s[15].u.u_zt  (
    .a(\s[15].u.y1 ),
    .b(\s[15].u.y2 ),
    .y(\s[15].u.zt )
  );
  g_or \s[16].u.u_cf  (
    .a(\s[16].u.cf0 ),
    .b(\s[16].u.cf2 ),
    .y(\s[16].u.cf )
  );
  g_or \s[16].u.u_cf0  (
    .a(\s[16].u.m00 ),
    .b(\s[16].u.m01 ),
    .y(\s[16].u.cf0 )
  );
  g_or \s[16].u.u_cf1  (
    .a(\s[16].u.y0 ),
    .b(\s[16].u.y1 ),
    .y(\s[16].u.cf1 )
  );
  g_or \s[16].u.u_cf2  (
    .a(\s[16].u.m10 ),
    .b(\s[16].u.cf1 ),
    .y(\s[16].u.cf2 )
  );
  g_or \s[16].u.u_ct  (
    .a(\s[16].u.ct0 ),
    .b(\s[16].u.ct1 ),
    .y(\s[16].u.ct )
  );
  g_or \s[16].u.u_ct0  (
    .a(\s[16].u.m02 ),
    .b(\s[16].u.m11 ),
    .y(\s[16].u.ct0 )
  );
  g_or \s[16].u.u_ct1  (
    .a(\s[16].u.m12 ),
    .b(\s[16].u.y2 ),
    .y(\s[16].u.ct1 )
  );
  g_or \s[16].u.u_dn  (
    .a(\s[16].u.done ),
    .b(\s[16].u.wq ),
    .y(\s[16].u.dn )
  );
  g_nor \s[16].u.u_dnb  (
    .a(\s[16].u.wm ),
    .b(\s[16].u.done ),
    .y(\s[16].u.dnb )
  );
  g_nor \s[16].u.u_done  (
    .a(\s[16].u.wq ),
    .b(\s[16].u.dnb ),
    .y(\s[16].u.done )
  );
  g_and \s[16].u.u_k0  (
    .a(\s[16].u.t0 ),
    .b(\s[16].u.q0 ),
    .y(\s[16].u.k0 )
  );
  g_or \s[16].u.u_k01  (
    .a(\s[16].u.k0 ),
    .b(\s[16].u.k1 ),
    .y(\s[16].u.k01 )
  );
  g_and \s[16].u.u_k1  (
    .a(\s[16].u.t1 ),
    .b(\s[16].u.q1 ),
    .y(\s[16].u.k1 )
  );
  g_and \s[16].u.u_k2  (
    .a(\s[16].u.t2 ),
    .b(\s[16].u.q2 ),
    .y(\s[16].u.k2 )
  );
  g_or \s[16].u.u_kc  (
    .a(\s[16].u.kc0 ),
    .b(\s[16].u.kc1 ),
    .y(\s[16].u.kc )
  );
  g_and \s[16].u.u_kc0  (
    .a(\s[15].u.ct ),
    .b(\s[16].u.mct ),
    .y(\s[16].u.kc0 )
  );
  g_and \s[16].u.u_kc1  (
    .a(\s[15].u.cf ),
    .b(\s[16].u.mcf ),
    .y(\s[16].u.kc1 )
  );
  g_or \s[16].u.u_ks  (
    .a(\s[16].u.ks0 ),
    .b(\s[16].u.ks1 ),
    .y(\s[16].u.ks )
  );
  g_and \s[16].u.u_ks0  (
    .a(\s[16].u.st ),
    .b(\s[16].u.mst ),
    .y(\s[16].u.ks0 )
  );
  g_and \s[16].u.u_ks1  (
    .a(\s[16].u.sf ),
    .b(\s[16].u.msf ),
    .y(\s[16].u.ks1 )
  );
  g_and \s[16].u.u_m00  (
    .a(\s[16].u.q0 ),
    .b(x0[16]),
    .y(\s[16].u.m00 )
  );
  g_and \s[16].u.u_m01  (
    .a(\s[16].u.q1 ),
    .b(x0[16]),
    .y(\s[16].u.m01 )
  );
  g_and \s[16].u.u_m02  (
    .a(\s[16].u.q2 ),
    .b(x0[16]),
    .y(\s[16].u.m02 )
  );
  g_and \s[16].u.u_m10  (
    .a(\s[16].u.q0 ),
    .b(x1[16]),
    .y(\s[16].u.m10 )
  );
  g_and \s[16].u.u_m11  (
    .a(\s[16].u.q1 ),
    .b(x1[16]),
    .y(\s[16].u.m11 )
  );
  g_and \s[16].u.u_m12  (
    .a(\s[16].u.q2 ),
    .b(x1[16]),
    .y(\s[16].u.m12 )
  );
  g_nor \s[16].u.u_mcf  (
    .a(\s[15].u.ct ),
    .b(\s[16].u.mct ),
    .y(\s[16].u.mcf )
  );
  g_nor \s[16].u.u_mct  (
    .a(\s[15].u.cf ),
    .b(\s[16].u.mcf ),
    .y(\s[16].u.mct )
  );
  g_nor \s[16].u.u_msf  (
    .a(\s[16].u.st ),
    .b(\s[16].u.mst ),
    .y(\s[16].u.msf )
  );
  g_nor \s[16].u.u_mst  (
    .a(\s[16].u.sf ),
    .b(\s[16].u.msf ),
    .y(\s[16].u.mst )
  );
  g_nor4 \s[16].u.u_q0  (
    .a(\s[16].u.t1 ),
    .b(\s[16].u.t2 ),
    .c(\s[16].u.q1 ),
    .d(\s[16].u.q2 ),
    .y(\s[16].u.q0 )
  );
  g_nor4 \s[16].u.u_q1  (
    .a(\s[16].u.t0 ),
    .b(\s[16].u.t2 ),
    .c(\s[16].u.q0 ),
    .d(\s[16].u.q2 ),
    .y(\s[16].u.q1 )
  );
  g_nor4 \s[16].u.u_q2  (
    .a(\s[16].u.t0 ),
    .b(\s[16].u.t1 ),
    .c(\s[16].u.q0 ),
    .d(\s[16].u.q1 ),
    .y(\s[16].u.q2 )
  );
  g_or \s[16].u.u_sf  (
    .a(\s[16].u.sf0 ),
    .b(\s[16].u.sf1 ),
    .y(\s[16].u.sf )
  );
  g_or \s[16].u.u_sf0  (
    .a(\s[16].u.m00 ),
    .b(\s[16].u.m02 ),
    .y(\s[16].u.sf0 )
  );
  g_or \s[16].u.u_sf1  (
    .a(\s[16].u.m11 ),
    .b(\s[15].u.y0 ),
    .y(\s[16].u.sf1 )
  );
  g_or \s[16].u.u_st  (
    .a(\s[16].u.st0 ),
    .b(\s[16].u.st1 ),
    .y(\s[16].u.st )
  );
  g_or \s[16].u.u_st0  (
    .a(\s[16].u.m01 ),
    .b(\s[16].u.m10 ),
    .y(\s[16].u.st0 )
  );
  g_or \s[16].u.u_st1  (
    .a(\s[16].u.m12 ),
    .b(\s[15].u.zt ),
    .y(\s[16].u.st1 )
  );
  g_and \s[16].u.u_t0  (
    .a(\s[16].u.tsf ),
    .b(\s[16].u.mcf ),
    .y(\s[16].u.t0 )
  );
  g_or \s[16].u.u_t1  (
    .a(\s[16].u.t1r ),
    .b(\s[16].u.t1b ),
    .y(\s[16].u.t1 )
  );
  g_and \s[16].u.u_t1a  (
    .a(\s[16].u.tst ),
    .b(\s[16].u.mcf ),
    .y(\s[16].u.t1a )
  );
  g_and \s[16].u.u_t1b  (
    .a(\s[16].u.tsf ),
    .b(\s[16].u.mct ),
    .y(\s[16].u.t1b )
  );
  g_or \s[16].u.u_t1r  (
    .a(\s[16].u.t1a ),
    .b(rst),
    .y(\s[16].u.t1r )
  );
  g_and \s[16].u.u_t2  (
    .a(\s[16].u.tst ),
    .b(\s[16].u.mct ),
    .y(\s[16].u.t2 )
  );
  g_nor3 \s[16].u.u_tr  (
    .a(\s[16].u.dnb ),
    .b(\s[16].u.wm ),
    .c(dbl),
    .y(\s[16].u.tr )
  );
  g_and \s[16].u.u_tsf  (
    .a(\s[16].u.msf ),
    .b(\s[16].u.tr ),
    .y(\s[16].u.tsf )
  );
  g_and \s[16].u.u_tst  (
    .a(\s[16].u.mst ),
    .b(\s[16].u.tr ),
    .y(\s[16].u.tst )
  );
  c2 \s[16].u.u_wm  (
    .a(\s[16].u.ks ),
    .b(\s[16].u.kc ),
    .q(\s[16].u.wm )
  );
  g_or \s[16].u.u_wq  (
    .a(\s[16].u.k01 ),
    .b(\s[16].u.k2 ),
    .y(\s[16].u.wq )
  );
  g_and \s[16].u.u_y0  (
    .a(\s[16].u.q0 ),
    .b(dbl),
    .y(\s[16].u.y0 )
  );
  g_and \s[16].u.u_y1  (
    .a(\s[16].u.q1 ),
    .b(dbl),
    .y(\s[16].u.y1 )
  );
  g_and \s[16].u.u_y2  (
    .a(\s[16].u.q2 ),
    .b(dbl),
    .y(\s[16].u.y2 )
  );
  g_or \s[16].u.u_zt  (
    .a(\s[16].u.y1 ),
    .b(\s[16].u.y2 ),
    .y(\s[16].u.zt )
  );
  g_or \s[17].u.u_cf  (
    .a(\s[17].u.cf0 ),
    .b(\s[17].u.cf2 ),
    .y(\s[17].u.cf )
  );
  g_or \s[17].u.u_cf0  (
    .a(\s[17].u.m00 ),
    .b(\s[17].u.m01 ),
    .y(\s[17].u.cf0 )
  );
  g_or \s[17].u.u_cf1  (
    .a(\s[17].u.y0 ),
    .b(\s[17].u.y1 ),
    .y(\s[17].u.cf1 )
  );
  g_or \s[17].u.u_cf2  (
    .a(\s[17].u.m10 ),
    .b(\s[17].u.cf1 ),
    .y(\s[17].u.cf2 )
  );
  g_or \s[17].u.u_ct  (
    .a(\s[17].u.ct0 ),
    .b(\s[17].u.ct1 ),
    .y(\s[17].u.ct )
  );
  g_or \s[17].u.u_ct0  (
    .a(\s[17].u.m02 ),
    .b(\s[17].u.m11 ),
    .y(\s[17].u.ct0 )
  );
  g_or \s[17].u.u_ct1  (
    .a(\s[17].u.m12 ),
    .b(\s[17].u.y2 ),
    .y(\s[17].u.ct1 )
  );
  g_or \s[17].u.u_dn  (
    .a(\s[17].u.done ),
    .b(\s[17].u.wq ),
    .y(\s[17].u.dn )
  );
  g_nor \s[17].u.u_dnb  (
    .a(\s[17].u.wm ),
    .b(\s[17].u.done ),
    .y(\s[17].u.dnb )
  );
  g_nor \s[17].u.u_done  (
    .a(\s[17].u.wq ),
    .b(\s[17].u.dnb ),
    .y(\s[17].u.done )
  );
  g_and \s[17].u.u_k0  (
    .a(\s[17].u.t0 ),
    .b(\s[17].u.q0 ),
    .y(\s[17].u.k0 )
  );
  g_or \s[17].u.u_k01  (
    .a(\s[17].u.k0 ),
    .b(\s[17].u.k1 ),
    .y(\s[17].u.k01 )
  );
  g_and \s[17].u.u_k1  (
    .a(\s[17].u.t1 ),
    .b(\s[17].u.q1 ),
    .y(\s[17].u.k1 )
  );
  g_and \s[17].u.u_k2  (
    .a(\s[17].u.t2 ),
    .b(\s[17].u.q2 ),
    .y(\s[17].u.k2 )
  );
  g_or \s[17].u.u_kc  (
    .a(\s[17].u.kc0 ),
    .b(\s[17].u.kc1 ),
    .y(\s[17].u.kc )
  );
  g_and \s[17].u.u_kc0  (
    .a(\s[16].u.ct ),
    .b(\s[17].u.mct ),
    .y(\s[17].u.kc0 )
  );
  g_and \s[17].u.u_kc1  (
    .a(\s[16].u.cf ),
    .b(\s[17].u.mcf ),
    .y(\s[17].u.kc1 )
  );
  g_or \s[17].u.u_ks  (
    .a(\s[17].u.ks0 ),
    .b(\s[17].u.ks1 ),
    .y(\s[17].u.ks )
  );
  g_and \s[17].u.u_ks0  (
    .a(\s[17].u.st ),
    .b(\s[17].u.mst ),
    .y(\s[17].u.ks0 )
  );
  g_and \s[17].u.u_ks1  (
    .a(\s[17].u.sf ),
    .b(\s[17].u.msf ),
    .y(\s[17].u.ks1 )
  );
  g_and \s[17].u.u_m00  (
    .a(\s[17].u.q0 ),
    .b(x0[17]),
    .y(\s[17].u.m00 )
  );
  g_and \s[17].u.u_m01  (
    .a(\s[17].u.q1 ),
    .b(x0[17]),
    .y(\s[17].u.m01 )
  );
  g_and \s[17].u.u_m02  (
    .a(\s[17].u.q2 ),
    .b(x0[17]),
    .y(\s[17].u.m02 )
  );
  g_and \s[17].u.u_m10  (
    .a(\s[17].u.q0 ),
    .b(x1[17]),
    .y(\s[17].u.m10 )
  );
  g_and \s[17].u.u_m11  (
    .a(\s[17].u.q1 ),
    .b(x1[17]),
    .y(\s[17].u.m11 )
  );
  g_and \s[17].u.u_m12  (
    .a(\s[17].u.q2 ),
    .b(x1[17]),
    .y(\s[17].u.m12 )
  );
  g_nor \s[17].u.u_mcf  (
    .a(\s[16].u.ct ),
    .b(\s[17].u.mct ),
    .y(\s[17].u.mcf )
  );
  g_nor \s[17].u.u_mct  (
    .a(\s[16].u.cf ),
    .b(\s[17].u.mcf ),
    .y(\s[17].u.mct )
  );
  g_nor \s[17].u.u_msf  (
    .a(\s[17].u.st ),
    .b(\s[17].u.mst ),
    .y(\s[17].u.msf )
  );
  g_nor \s[17].u.u_mst  (
    .a(\s[17].u.sf ),
    .b(\s[17].u.msf ),
    .y(\s[17].u.mst )
  );
  g_nor4 \s[17].u.u_q0  (
    .a(\s[17].u.t1 ),
    .b(\s[17].u.t2 ),
    .c(\s[17].u.q1 ),
    .d(\s[17].u.q2 ),
    .y(\s[17].u.q0 )
  );
  g_nor4 \s[17].u.u_q1  (
    .a(\s[17].u.t0 ),
    .b(\s[17].u.t2 ),
    .c(\s[17].u.q0 ),
    .d(\s[17].u.q2 ),
    .y(\s[17].u.q1 )
  );
  g_nor4 \s[17].u.u_q2  (
    .a(\s[17].u.t0 ),
    .b(\s[17].u.t1 ),
    .c(\s[17].u.q0 ),
    .d(\s[17].u.q1 ),
    .y(\s[17].u.q2 )
  );
  g_or \s[17].u.u_sf  (
    .a(\s[17].u.sf0 ),
    .b(\s[17].u.sf1 ),
    .y(\s[17].u.sf )
  );
  g_or \s[17].u.u_sf0  (
    .a(\s[17].u.m00 ),
    .b(\s[17].u.m02 ),
    .y(\s[17].u.sf0 )
  );
  g_or \s[17].u.u_sf1  (
    .a(\s[17].u.m11 ),
    .b(\s[16].u.y0 ),
    .y(\s[17].u.sf1 )
  );
  g_or \s[17].u.u_st  (
    .a(\s[17].u.st0 ),
    .b(\s[17].u.st1 ),
    .y(\s[17].u.st )
  );
  g_or \s[17].u.u_st0  (
    .a(\s[17].u.m01 ),
    .b(\s[17].u.m10 ),
    .y(\s[17].u.st0 )
  );
  g_or \s[17].u.u_st1  (
    .a(\s[17].u.m12 ),
    .b(\s[16].u.zt ),
    .y(\s[17].u.st1 )
  );
  g_and \s[17].u.u_t0  (
    .a(\s[17].u.tsf ),
    .b(\s[17].u.mcf ),
    .y(\s[17].u.t0 )
  );
  g_or \s[17].u.u_t1  (
    .a(\s[17].u.t1r ),
    .b(\s[17].u.t1b ),
    .y(\s[17].u.t1 )
  );
  g_and \s[17].u.u_t1a  (
    .a(\s[17].u.tst ),
    .b(\s[17].u.mcf ),
    .y(\s[17].u.t1a )
  );
  g_and \s[17].u.u_t1b  (
    .a(\s[17].u.tsf ),
    .b(\s[17].u.mct ),
    .y(\s[17].u.t1b )
  );
  g_or \s[17].u.u_t1r  (
    .a(\s[17].u.t1a ),
    .b(rst),
    .y(\s[17].u.t1r )
  );
  g_and \s[17].u.u_t2  (
    .a(\s[17].u.tst ),
    .b(\s[17].u.mct ),
    .y(\s[17].u.t2 )
  );
  g_nor3 \s[17].u.u_tr  (
    .a(\s[17].u.dnb ),
    .b(\s[17].u.wm ),
    .c(dbl),
    .y(\s[17].u.tr )
  );
  g_and \s[17].u.u_tsf  (
    .a(\s[17].u.msf ),
    .b(\s[17].u.tr ),
    .y(\s[17].u.tsf )
  );
  g_and \s[17].u.u_tst  (
    .a(\s[17].u.mst ),
    .b(\s[17].u.tr ),
    .y(\s[17].u.tst )
  );
  c2 \s[17].u.u_wm  (
    .a(\s[17].u.ks ),
    .b(\s[17].u.kc ),
    .q(\s[17].u.wm )
  );
  g_or \s[17].u.u_wq  (
    .a(\s[17].u.k01 ),
    .b(\s[17].u.k2 ),
    .y(\s[17].u.wq )
  );
  g_and \s[17].u.u_y0  (
    .a(\s[17].u.q0 ),
    .b(dbl),
    .y(\s[17].u.y0 )
  );
  g_and \s[17].u.u_y1  (
    .a(\s[17].u.q1 ),
    .b(dbl),
    .y(\s[17].u.y1 )
  );
  g_and \s[17].u.u_y2  (
    .a(\s[17].u.q2 ),
    .b(dbl),
    .y(\s[17].u.y2 )
  );
  g_or \s[17].u.u_zt  (
    .a(\s[17].u.y1 ),
    .b(\s[17].u.y2 ),
    .y(\s[17].u.zt )
  );
  g_or \s[18].u.u_cf  (
    .a(\s[18].u.cf0 ),
    .b(\s[18].u.cf2 ),
    .y(\s[18].u.cf )
  );
  g_or \s[18].u.u_cf0  (
    .a(\s[18].u.m00 ),
    .b(\s[18].u.m01 ),
    .y(\s[18].u.cf0 )
  );
  g_or \s[18].u.u_cf1  (
    .a(\s[18].u.y0 ),
    .b(\s[18].u.y1 ),
    .y(\s[18].u.cf1 )
  );
  g_or \s[18].u.u_cf2  (
    .a(\s[18].u.m10 ),
    .b(\s[18].u.cf1 ),
    .y(\s[18].u.cf2 )
  );
  g_or \s[18].u.u_ct  (
    .a(\s[18].u.ct0 ),
    .b(\s[18].u.ct1 ),
    .y(\s[18].u.ct )
  );
  g_or \s[18].u.u_ct0  (
    .a(\s[18].u.m02 ),
    .b(\s[18].u.m11 ),
    .y(\s[18].u.ct0 )
  );
  g_or \s[18].u.u_ct1  (
    .a(\s[18].u.m12 ),
    .b(\s[18].u.y2 ),
    .y(\s[18].u.ct1 )
  );
  g_or \s[18].u.u_dn  (
    .a(\s[18].u.done ),
    .b(\s[18].u.wq ),
    .y(\s[18].u.dn )
  );
  g_nor \s[18].u.u_dnb  (
    .a(\s[18].u.wm ),
    .b(\s[18].u.done ),
    .y(\s[18].u.dnb )
  );
  g_nor \s[18].u.u_done  (
    .a(\s[18].u.wq ),
    .b(\s[18].u.dnb ),
    .y(\s[18].u.done )
  );
  g_and \s[18].u.u_k0  (
    .a(\s[18].u.t0 ),
    .b(\s[18].u.q0 ),
    .y(\s[18].u.k0 )
  );
  g_or \s[18].u.u_k01  (
    .a(\s[18].u.k0 ),
    .b(\s[18].u.k1 ),
    .y(\s[18].u.k01 )
  );
  g_and \s[18].u.u_k1  (
    .a(\s[18].u.t1 ),
    .b(\s[18].u.q1 ),
    .y(\s[18].u.k1 )
  );
  g_and \s[18].u.u_k2  (
    .a(\s[18].u.t2 ),
    .b(\s[18].u.q2 ),
    .y(\s[18].u.k2 )
  );
  g_or \s[18].u.u_kc  (
    .a(\s[18].u.kc0 ),
    .b(\s[18].u.kc1 ),
    .y(\s[18].u.kc )
  );
  g_and \s[18].u.u_kc0  (
    .a(\s[17].u.ct ),
    .b(\s[18].u.mct ),
    .y(\s[18].u.kc0 )
  );
  g_and \s[18].u.u_kc1  (
    .a(\s[17].u.cf ),
    .b(\s[18].u.mcf ),
    .y(\s[18].u.kc1 )
  );
  g_or \s[18].u.u_ks  (
    .a(\s[18].u.ks0 ),
    .b(\s[18].u.ks1 ),
    .y(\s[18].u.ks )
  );
  g_and \s[18].u.u_ks0  (
    .a(\s[18].u.st ),
    .b(\s[18].u.mst ),
    .y(\s[18].u.ks0 )
  );
  g_and \s[18].u.u_ks1  (
    .a(\s[18].u.sf ),
    .b(\s[18].u.msf ),
    .y(\s[18].u.ks1 )
  );
  g_and \s[18].u.u_m00  (
    .a(\s[18].u.q0 ),
    .b(x0[18]),
    .y(\s[18].u.m00 )
  );
  g_and \s[18].u.u_m01  (
    .a(\s[18].u.q1 ),
    .b(x0[18]),
    .y(\s[18].u.m01 )
  );
  g_and \s[18].u.u_m02  (
    .a(\s[18].u.q2 ),
    .b(x0[18]),
    .y(\s[18].u.m02 )
  );
  g_and \s[18].u.u_m10  (
    .a(\s[18].u.q0 ),
    .b(x1[18]),
    .y(\s[18].u.m10 )
  );
  g_and \s[18].u.u_m11  (
    .a(\s[18].u.q1 ),
    .b(x1[18]),
    .y(\s[18].u.m11 )
  );
  g_and \s[18].u.u_m12  (
    .a(\s[18].u.q2 ),
    .b(x1[18]),
    .y(\s[18].u.m12 )
  );
  g_nor \s[18].u.u_mcf  (
    .a(\s[17].u.ct ),
    .b(\s[18].u.mct ),
    .y(\s[18].u.mcf )
  );
  g_nor \s[18].u.u_mct  (
    .a(\s[17].u.cf ),
    .b(\s[18].u.mcf ),
    .y(\s[18].u.mct )
  );
  g_nor \s[18].u.u_msf  (
    .a(\s[18].u.st ),
    .b(\s[18].u.mst ),
    .y(\s[18].u.msf )
  );
  g_nor \s[18].u.u_mst  (
    .a(\s[18].u.sf ),
    .b(\s[18].u.msf ),
    .y(\s[18].u.mst )
  );
  g_nor4 \s[18].u.u_q0  (
    .a(\s[18].u.t1 ),
    .b(\s[18].u.t2 ),
    .c(\s[18].u.q1 ),
    .d(\s[18].u.q2 ),
    .y(\s[18].u.q0 )
  );
  g_nor4 \s[18].u.u_q1  (
    .a(\s[18].u.t0 ),
    .b(\s[18].u.t2 ),
    .c(\s[18].u.q0 ),
    .d(\s[18].u.q2 ),
    .y(\s[18].u.q1 )
  );
  g_nor4 \s[18].u.u_q2  (
    .a(\s[18].u.t0 ),
    .b(\s[18].u.t1 ),
    .c(\s[18].u.q0 ),
    .d(\s[18].u.q1 ),
    .y(\s[18].u.q2 )
  );
  g_or \s[18].u.u_sf  (
    .a(\s[18].u.sf0 ),
    .b(\s[18].u.sf1 ),
    .y(\s[18].u.sf )
  );
  g_or \s[18].u.u_sf0  (
    .a(\s[18].u.m00 ),
    .b(\s[18].u.m02 ),
    .y(\s[18].u.sf0 )
  );
  g_or \s[18].u.u_sf1  (
    .a(\s[18].u.m11 ),
    .b(\s[17].u.y0 ),
    .y(\s[18].u.sf1 )
  );
  g_or \s[18].u.u_st  (
    .a(\s[18].u.st0 ),
    .b(\s[18].u.st1 ),
    .y(\s[18].u.st )
  );
  g_or \s[18].u.u_st0  (
    .a(\s[18].u.m01 ),
    .b(\s[18].u.m10 ),
    .y(\s[18].u.st0 )
  );
  g_or \s[18].u.u_st1  (
    .a(\s[18].u.m12 ),
    .b(\s[17].u.zt ),
    .y(\s[18].u.st1 )
  );
  g_and \s[18].u.u_t0  (
    .a(\s[18].u.tsf ),
    .b(\s[18].u.mcf ),
    .y(\s[18].u.t0 )
  );
  g_or \s[18].u.u_t1  (
    .a(\s[18].u.t1r ),
    .b(\s[18].u.t1b ),
    .y(\s[18].u.t1 )
  );
  g_and \s[18].u.u_t1a  (
    .a(\s[18].u.tst ),
    .b(\s[18].u.mcf ),
    .y(\s[18].u.t1a )
  );
  g_and \s[18].u.u_t1b  (
    .a(\s[18].u.tsf ),
    .b(\s[18].u.mct ),
    .y(\s[18].u.t1b )
  );
  g_or \s[18].u.u_t1r  (
    .a(\s[18].u.t1a ),
    .b(rst),
    .y(\s[18].u.t1r )
  );
  g_and \s[18].u.u_t2  (
    .a(\s[18].u.tst ),
    .b(\s[18].u.mct ),
    .y(\s[18].u.t2 )
  );
  g_nor3 \s[18].u.u_tr  (
    .a(\s[18].u.dnb ),
    .b(\s[18].u.wm ),
    .c(dbl),
    .y(\s[18].u.tr )
  );
  g_and \s[18].u.u_tsf  (
    .a(\s[18].u.msf ),
    .b(\s[18].u.tr ),
    .y(\s[18].u.tsf )
  );
  g_and \s[18].u.u_tst  (
    .a(\s[18].u.mst ),
    .b(\s[18].u.tr ),
    .y(\s[18].u.tst )
  );
  c2 \s[18].u.u_wm  (
    .a(\s[18].u.ks ),
    .b(\s[18].u.kc ),
    .q(\s[18].u.wm )
  );
  g_or \s[18].u.u_wq  (
    .a(\s[18].u.k01 ),
    .b(\s[18].u.k2 ),
    .y(\s[18].u.wq )
  );
  g_and \s[18].u.u_y0  (
    .a(\s[18].u.q0 ),
    .b(dbl),
    .y(\s[18].u.y0 )
  );
  g_and \s[18].u.u_y1  (
    .a(\s[18].u.q1 ),
    .b(dbl),
    .y(\s[18].u.y1 )
  );
  g_and \s[18].u.u_y2  (
    .a(\s[18].u.q2 ),
    .b(dbl),
    .y(\s[18].u.y2 )
  );
  g_or \s[18].u.u_zt  (
    .a(\s[18].u.y1 ),
    .b(\s[18].u.y2 ),
    .y(\s[18].u.zt )
  );
  g_or \s[19].u.u_cf  (
    .a(\s[19].u.cf0 ),
    .b(\s[19].u.cf2 ),
    .y(\s[19].u.cf )
  );
  g_or \s[19].u.u_cf0  (
    .a(\s[19].u.m00 ),
    .b(\s[19].u.m01 ),
    .y(\s[19].u.cf0 )
  );
  g_or \s[19].u.u_cf1  (
    .a(\s[19].u.y0 ),
    .b(\s[19].u.y1 ),
    .y(\s[19].u.cf1 )
  );
  g_or \s[19].u.u_cf2  (
    .a(\s[19].u.m10 ),
    .b(\s[19].u.cf1 ),
    .y(\s[19].u.cf2 )
  );
  g_or \s[19].u.u_ct  (
    .a(\s[19].u.ct0 ),
    .b(\s[19].u.ct1 ),
    .y(\s[19].u.ct )
  );
  g_or \s[19].u.u_ct0  (
    .a(\s[19].u.m02 ),
    .b(\s[19].u.m11 ),
    .y(\s[19].u.ct0 )
  );
  g_or \s[19].u.u_ct1  (
    .a(\s[19].u.m12 ),
    .b(\s[19].u.y2 ),
    .y(\s[19].u.ct1 )
  );
  g_or \s[19].u.u_dn  (
    .a(\s[19].u.done ),
    .b(\s[19].u.wq ),
    .y(\s[19].u.dn )
  );
  g_nor \s[19].u.u_dnb  (
    .a(\s[19].u.wm ),
    .b(\s[19].u.done ),
    .y(\s[19].u.dnb )
  );
  g_nor \s[19].u.u_done  (
    .a(\s[19].u.wq ),
    .b(\s[19].u.dnb ),
    .y(\s[19].u.done )
  );
  g_and \s[19].u.u_k0  (
    .a(\s[19].u.t0 ),
    .b(\s[19].u.q0 ),
    .y(\s[19].u.k0 )
  );
  g_or \s[19].u.u_k01  (
    .a(\s[19].u.k0 ),
    .b(\s[19].u.k1 ),
    .y(\s[19].u.k01 )
  );
  g_and \s[19].u.u_k1  (
    .a(\s[19].u.t1 ),
    .b(\s[19].u.q1 ),
    .y(\s[19].u.k1 )
  );
  g_and \s[19].u.u_k2  (
    .a(\s[19].u.t2 ),
    .b(\s[19].u.q2 ),
    .y(\s[19].u.k2 )
  );
  g_or \s[19].u.u_kc  (
    .a(\s[19].u.kc0 ),
    .b(\s[19].u.kc1 ),
    .y(\s[19].u.kc )
  );
  g_and \s[19].u.u_kc0  (
    .a(\s[18].u.ct ),
    .b(\s[19].u.mct ),
    .y(\s[19].u.kc0 )
  );
  g_and \s[19].u.u_kc1  (
    .a(\s[18].u.cf ),
    .b(\s[19].u.mcf ),
    .y(\s[19].u.kc1 )
  );
  g_or \s[19].u.u_ks  (
    .a(\s[19].u.ks0 ),
    .b(\s[19].u.ks1 ),
    .y(\s[19].u.ks )
  );
  g_and \s[19].u.u_ks0  (
    .a(\s[19].u.st ),
    .b(\s[19].u.mst ),
    .y(\s[19].u.ks0 )
  );
  g_and \s[19].u.u_ks1  (
    .a(\s[19].u.sf ),
    .b(\s[19].u.msf ),
    .y(\s[19].u.ks1 )
  );
  g_and \s[19].u.u_m00  (
    .a(\s[19].u.q0 ),
    .b(x0[19]),
    .y(\s[19].u.m00 )
  );
  g_and \s[19].u.u_m01  (
    .a(\s[19].u.q1 ),
    .b(x0[19]),
    .y(\s[19].u.m01 )
  );
  g_and \s[19].u.u_m02  (
    .a(\s[19].u.q2 ),
    .b(x0[19]),
    .y(\s[19].u.m02 )
  );
  g_and \s[19].u.u_m10  (
    .a(\s[19].u.q0 ),
    .b(x1[19]),
    .y(\s[19].u.m10 )
  );
  g_and \s[19].u.u_m11  (
    .a(\s[19].u.q1 ),
    .b(x1[19]),
    .y(\s[19].u.m11 )
  );
  g_and \s[19].u.u_m12  (
    .a(\s[19].u.q2 ),
    .b(x1[19]),
    .y(\s[19].u.m12 )
  );
  g_nor \s[19].u.u_mcf  (
    .a(\s[18].u.ct ),
    .b(\s[19].u.mct ),
    .y(\s[19].u.mcf )
  );
  g_nor \s[19].u.u_mct  (
    .a(\s[18].u.cf ),
    .b(\s[19].u.mcf ),
    .y(\s[19].u.mct )
  );
  g_nor \s[19].u.u_msf  (
    .a(\s[19].u.st ),
    .b(\s[19].u.mst ),
    .y(\s[19].u.msf )
  );
  g_nor \s[19].u.u_mst  (
    .a(\s[19].u.sf ),
    .b(\s[19].u.msf ),
    .y(\s[19].u.mst )
  );
  g_nor4 \s[19].u.u_q0  (
    .a(\s[19].u.t1 ),
    .b(\s[19].u.t2 ),
    .c(\s[19].u.q1 ),
    .d(\s[19].u.q2 ),
    .y(\s[19].u.q0 )
  );
  g_nor4 \s[19].u.u_q1  (
    .a(\s[19].u.t0 ),
    .b(\s[19].u.t2 ),
    .c(\s[19].u.q0 ),
    .d(\s[19].u.q2 ),
    .y(\s[19].u.q1 )
  );
  g_nor4 \s[19].u.u_q2  (
    .a(\s[19].u.t0 ),
    .b(\s[19].u.t1 ),
    .c(\s[19].u.q0 ),
    .d(\s[19].u.q1 ),
    .y(\s[19].u.q2 )
  );
  g_or \s[19].u.u_sf  (
    .a(\s[19].u.sf0 ),
    .b(\s[19].u.sf1 ),
    .y(\s[19].u.sf )
  );
  g_or \s[19].u.u_sf0  (
    .a(\s[19].u.m00 ),
    .b(\s[19].u.m02 ),
    .y(\s[19].u.sf0 )
  );
  g_or \s[19].u.u_sf1  (
    .a(\s[19].u.m11 ),
    .b(\s[18].u.y0 ),
    .y(\s[19].u.sf1 )
  );
  g_or \s[19].u.u_st  (
    .a(\s[19].u.st0 ),
    .b(\s[19].u.st1 ),
    .y(\s[19].u.st )
  );
  g_or \s[19].u.u_st0  (
    .a(\s[19].u.m01 ),
    .b(\s[19].u.m10 ),
    .y(\s[19].u.st0 )
  );
  g_or \s[19].u.u_st1  (
    .a(\s[19].u.m12 ),
    .b(\s[18].u.zt ),
    .y(\s[19].u.st1 )
  );
  g_and \s[19].u.u_t0  (
    .a(\s[19].u.tsf ),
    .b(\s[19].u.mcf ),
    .y(\s[19].u.t0 )
  );
  g_or \s[19].u.u_t1  (
    .a(\s[19].u.t1r ),
    .b(\s[19].u.t1b ),
    .y(\s[19].u.t1 )
  );
  g_and \s[19].u.u_t1a  (
    .a(\s[19].u.tst ),
    .b(\s[19].u.mcf ),
    .y(\s[19].u.t1a )
  );
  g_and \s[19].u.u_t1b  (
    .a(\s[19].u.tsf ),
    .b(\s[19].u.mct ),
    .y(\s[19].u.t1b )
  );
  g_or \s[19].u.u_t1r  (
    .a(\s[19].u.t1a ),
    .b(rst),
    .y(\s[19].u.t1r )
  );
  g_and \s[19].u.u_t2  (
    .a(\s[19].u.tst ),
    .b(\s[19].u.mct ),
    .y(\s[19].u.t2 )
  );
  g_nor3 \s[19].u.u_tr  (
    .a(\s[19].u.dnb ),
    .b(\s[19].u.wm ),
    .c(dbl),
    .y(\s[19].u.tr )
  );
  g_and \s[19].u.u_tsf  (
    .a(\s[19].u.msf ),
    .b(\s[19].u.tr ),
    .y(\s[19].u.tsf )
  );
  g_and \s[19].u.u_tst  (
    .a(\s[19].u.mst ),
    .b(\s[19].u.tr ),
    .y(\s[19].u.tst )
  );
  c2 \s[19].u.u_wm  (
    .a(\s[19].u.ks ),
    .b(\s[19].u.kc ),
    .q(\s[19].u.wm )
  );
  g_or \s[19].u.u_wq  (
    .a(\s[19].u.k01 ),
    .b(\s[19].u.k2 ),
    .y(\s[19].u.wq )
  );
  g_and \s[19].u.u_y0  (
    .a(\s[19].u.q0 ),
    .b(dbl),
    .y(\s[19].u.y0 )
  );
  g_and \s[19].u.u_y1  (
    .a(\s[19].u.q1 ),
    .b(dbl),
    .y(\s[19].u.y1 )
  );
  g_and \s[19].u.u_y2  (
    .a(\s[19].u.q2 ),
    .b(dbl),
    .y(\s[19].u.y2 )
  );
  g_or \s[19].u.u_zt  (
    .a(\s[19].u.y1 ),
    .b(\s[19].u.y2 ),
    .y(\s[19].u.zt )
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
  g_or \s[20].u.u_cf  (
    .a(\s[20].u.cf0 ),
    .b(\s[20].u.cf2 ),
    .y(\s[20].u.cf )
  );
  g_or \s[20].u.u_cf0  (
    .a(\s[20].u.m00 ),
    .b(\s[20].u.m01 ),
    .y(\s[20].u.cf0 )
  );
  g_or \s[20].u.u_cf1  (
    .a(\s[20].u.y0 ),
    .b(\s[20].u.y1 ),
    .y(\s[20].u.cf1 )
  );
  g_or \s[20].u.u_cf2  (
    .a(\s[20].u.m10 ),
    .b(\s[20].u.cf1 ),
    .y(\s[20].u.cf2 )
  );
  g_or \s[20].u.u_ct  (
    .a(\s[20].u.ct0 ),
    .b(\s[20].u.ct1 ),
    .y(\s[20].u.ct )
  );
  g_or \s[20].u.u_ct0  (
    .a(\s[20].u.m02 ),
    .b(\s[20].u.m11 ),
    .y(\s[20].u.ct0 )
  );
  g_or \s[20].u.u_ct1  (
    .a(\s[20].u.m12 ),
    .b(\s[20].u.y2 ),
    .y(\s[20].u.ct1 )
  );
  g_or \s[20].u.u_dn  (
    .a(\s[20].u.done ),
    .b(\s[20].u.wq ),
    .y(\s[20].u.dn )
  );
  g_nor \s[20].u.u_dnb  (
    .a(\s[20].u.wm ),
    .b(\s[20].u.done ),
    .y(\s[20].u.dnb )
  );
  g_nor \s[20].u.u_done  (
    .a(\s[20].u.wq ),
    .b(\s[20].u.dnb ),
    .y(\s[20].u.done )
  );
  g_and \s[20].u.u_k0  (
    .a(\s[20].u.t0 ),
    .b(\s[20].u.q0 ),
    .y(\s[20].u.k0 )
  );
  g_or \s[20].u.u_k01  (
    .a(\s[20].u.k0 ),
    .b(\s[20].u.k1 ),
    .y(\s[20].u.k01 )
  );
  g_and \s[20].u.u_k1  (
    .a(\s[20].u.t1 ),
    .b(\s[20].u.q1 ),
    .y(\s[20].u.k1 )
  );
  g_and \s[20].u.u_k2  (
    .a(\s[20].u.t2 ),
    .b(\s[20].u.q2 ),
    .y(\s[20].u.k2 )
  );
  g_or \s[20].u.u_kc  (
    .a(\s[20].u.kc0 ),
    .b(\s[20].u.kc1 ),
    .y(\s[20].u.kc )
  );
  g_and \s[20].u.u_kc0  (
    .a(\s[19].u.ct ),
    .b(\s[20].u.mct ),
    .y(\s[20].u.kc0 )
  );
  g_and \s[20].u.u_kc1  (
    .a(\s[19].u.cf ),
    .b(\s[20].u.mcf ),
    .y(\s[20].u.kc1 )
  );
  g_or \s[20].u.u_ks  (
    .a(\s[20].u.ks0 ),
    .b(\s[20].u.ks1 ),
    .y(\s[20].u.ks )
  );
  g_and \s[20].u.u_ks0  (
    .a(\s[20].u.st ),
    .b(\s[20].u.mst ),
    .y(\s[20].u.ks0 )
  );
  g_and \s[20].u.u_ks1  (
    .a(\s[20].u.sf ),
    .b(\s[20].u.msf ),
    .y(\s[20].u.ks1 )
  );
  g_and \s[20].u.u_m00  (
    .a(\s[20].u.q0 ),
    .b(x0[20]),
    .y(\s[20].u.m00 )
  );
  g_and \s[20].u.u_m01  (
    .a(\s[20].u.q1 ),
    .b(x0[20]),
    .y(\s[20].u.m01 )
  );
  g_and \s[20].u.u_m02  (
    .a(\s[20].u.q2 ),
    .b(x0[20]),
    .y(\s[20].u.m02 )
  );
  g_and \s[20].u.u_m10  (
    .a(\s[20].u.q0 ),
    .b(x1[20]),
    .y(\s[20].u.m10 )
  );
  g_and \s[20].u.u_m11  (
    .a(\s[20].u.q1 ),
    .b(x1[20]),
    .y(\s[20].u.m11 )
  );
  g_and \s[20].u.u_m12  (
    .a(\s[20].u.q2 ),
    .b(x1[20]),
    .y(\s[20].u.m12 )
  );
  g_nor \s[20].u.u_mcf  (
    .a(\s[19].u.ct ),
    .b(\s[20].u.mct ),
    .y(\s[20].u.mcf )
  );
  g_nor \s[20].u.u_mct  (
    .a(\s[19].u.cf ),
    .b(\s[20].u.mcf ),
    .y(\s[20].u.mct )
  );
  g_nor \s[20].u.u_msf  (
    .a(\s[20].u.st ),
    .b(\s[20].u.mst ),
    .y(\s[20].u.msf )
  );
  g_nor \s[20].u.u_mst  (
    .a(\s[20].u.sf ),
    .b(\s[20].u.msf ),
    .y(\s[20].u.mst )
  );
  g_nor4 \s[20].u.u_q0  (
    .a(\s[20].u.t1 ),
    .b(\s[20].u.t2 ),
    .c(\s[20].u.q1 ),
    .d(\s[20].u.q2 ),
    .y(\s[20].u.q0 )
  );
  g_nor4 \s[20].u.u_q1  (
    .a(\s[20].u.t0 ),
    .b(\s[20].u.t2 ),
    .c(\s[20].u.q0 ),
    .d(\s[20].u.q2 ),
    .y(\s[20].u.q1 )
  );
  g_nor4 \s[20].u.u_q2  (
    .a(\s[20].u.t0 ),
    .b(\s[20].u.t1 ),
    .c(\s[20].u.q0 ),
    .d(\s[20].u.q1 ),
    .y(\s[20].u.q2 )
  );
  g_or \s[20].u.u_sf  (
    .a(\s[20].u.sf0 ),
    .b(\s[20].u.sf1 ),
    .y(\s[20].u.sf )
  );
  g_or \s[20].u.u_sf0  (
    .a(\s[20].u.m00 ),
    .b(\s[20].u.m02 ),
    .y(\s[20].u.sf0 )
  );
  g_or \s[20].u.u_sf1  (
    .a(\s[20].u.m11 ),
    .b(\s[19].u.y0 ),
    .y(\s[20].u.sf1 )
  );
  g_or \s[20].u.u_st  (
    .a(\s[20].u.st0 ),
    .b(\s[20].u.st1 ),
    .y(\s[20].u.st )
  );
  g_or \s[20].u.u_st0  (
    .a(\s[20].u.m01 ),
    .b(\s[20].u.m10 ),
    .y(\s[20].u.st0 )
  );
  g_or \s[20].u.u_st1  (
    .a(\s[20].u.m12 ),
    .b(\s[19].u.zt ),
    .y(\s[20].u.st1 )
  );
  g_and \s[20].u.u_t0  (
    .a(\s[20].u.tsf ),
    .b(\s[20].u.mcf ),
    .y(\s[20].u.t0 )
  );
  g_or \s[20].u.u_t1  (
    .a(\s[20].u.t1r ),
    .b(\s[20].u.t1b ),
    .y(\s[20].u.t1 )
  );
  g_and \s[20].u.u_t1a  (
    .a(\s[20].u.tst ),
    .b(\s[20].u.mcf ),
    .y(\s[20].u.t1a )
  );
  g_and \s[20].u.u_t1b  (
    .a(\s[20].u.tsf ),
    .b(\s[20].u.mct ),
    .y(\s[20].u.t1b )
  );
  g_or \s[20].u.u_t1r  (
    .a(\s[20].u.t1a ),
    .b(rst),
    .y(\s[20].u.t1r )
  );
  g_and \s[20].u.u_t2  (
    .a(\s[20].u.tst ),
    .b(\s[20].u.mct ),
    .y(\s[20].u.t2 )
  );
  g_nor3 \s[20].u.u_tr  (
    .a(\s[20].u.dnb ),
    .b(\s[20].u.wm ),
    .c(dbl),
    .y(\s[20].u.tr )
  );
  g_and \s[20].u.u_tsf  (
    .a(\s[20].u.msf ),
    .b(\s[20].u.tr ),
    .y(\s[20].u.tsf )
  );
  g_and \s[20].u.u_tst  (
    .a(\s[20].u.mst ),
    .b(\s[20].u.tr ),
    .y(\s[20].u.tst )
  );
  c2 \s[20].u.u_wm  (
    .a(\s[20].u.ks ),
    .b(\s[20].u.kc ),
    .q(\s[20].u.wm )
  );
  g_or \s[20].u.u_wq  (
    .a(\s[20].u.k01 ),
    .b(\s[20].u.k2 ),
    .y(\s[20].u.wq )
  );
  g_and \s[20].u.u_y0  (
    .a(\s[20].u.q0 ),
    .b(dbl),
    .y(\s[20].u.y0 )
  );
  g_and \s[20].u.u_y1  (
    .a(\s[20].u.q1 ),
    .b(dbl),
    .y(\s[20].u.y1 )
  );
  g_and \s[20].u.u_y2  (
    .a(\s[20].u.q2 ),
    .b(dbl),
    .y(\s[20].u.y2 )
  );
  g_or \s[20].u.u_zt  (
    .a(\s[20].u.y1 ),
    .b(\s[20].u.y2 ),
    .y(\s[20].u.zt )
  );
  g_or \s[21].u.u_cf  (
    .a(\s[21].u.cf0 ),
    .b(\s[21].u.cf2 ),
    .y(\s[21].u.cf )
  );
  g_or \s[21].u.u_cf0  (
    .a(\s[21].u.m00 ),
    .b(\s[21].u.m01 ),
    .y(\s[21].u.cf0 )
  );
  g_or \s[21].u.u_cf1  (
    .a(\s[21].u.y0 ),
    .b(\s[21].u.y1 ),
    .y(\s[21].u.cf1 )
  );
  g_or \s[21].u.u_cf2  (
    .a(\s[21].u.m10 ),
    .b(\s[21].u.cf1 ),
    .y(\s[21].u.cf2 )
  );
  g_or \s[21].u.u_ct  (
    .a(\s[21].u.ct0 ),
    .b(\s[21].u.ct1 ),
    .y(\s[21].u.ct )
  );
  g_or \s[21].u.u_ct0  (
    .a(\s[21].u.m02 ),
    .b(\s[21].u.m11 ),
    .y(\s[21].u.ct0 )
  );
  g_or \s[21].u.u_ct1  (
    .a(\s[21].u.m12 ),
    .b(\s[21].u.y2 ),
    .y(\s[21].u.ct1 )
  );
  g_or \s[21].u.u_dn  (
    .a(\s[21].u.done ),
    .b(\s[21].u.wq ),
    .y(\s[21].u.dn )
  );
  g_nor \s[21].u.u_dnb  (
    .a(\s[21].u.wm ),
    .b(\s[21].u.done ),
    .y(\s[21].u.dnb )
  );
  g_nor \s[21].u.u_done  (
    .a(\s[21].u.wq ),
    .b(\s[21].u.dnb ),
    .y(\s[21].u.done )
  );
  g_and \s[21].u.u_k0  (
    .a(\s[21].u.t0 ),
    .b(\s[21].u.q0 ),
    .y(\s[21].u.k0 )
  );
  g_or \s[21].u.u_k01  (
    .a(\s[21].u.k0 ),
    .b(\s[21].u.k1 ),
    .y(\s[21].u.k01 )
  );
  g_and \s[21].u.u_k1  (
    .a(\s[21].u.t1 ),
    .b(\s[21].u.q1 ),
    .y(\s[21].u.k1 )
  );
  g_and \s[21].u.u_k2  (
    .a(\s[21].u.t2 ),
    .b(\s[21].u.q2 ),
    .y(\s[21].u.k2 )
  );
  g_or \s[21].u.u_kc  (
    .a(\s[21].u.kc0 ),
    .b(\s[21].u.kc1 ),
    .y(\s[21].u.kc )
  );
  g_and \s[21].u.u_kc0  (
    .a(\s[20].u.ct ),
    .b(\s[21].u.mct ),
    .y(\s[21].u.kc0 )
  );
  g_and \s[21].u.u_kc1  (
    .a(\s[20].u.cf ),
    .b(\s[21].u.mcf ),
    .y(\s[21].u.kc1 )
  );
  g_or \s[21].u.u_ks  (
    .a(\s[21].u.ks0 ),
    .b(\s[21].u.ks1 ),
    .y(\s[21].u.ks )
  );
  g_and \s[21].u.u_ks0  (
    .a(\s[21].u.st ),
    .b(\s[21].u.mst ),
    .y(\s[21].u.ks0 )
  );
  g_and \s[21].u.u_ks1  (
    .a(\s[21].u.sf ),
    .b(\s[21].u.msf ),
    .y(\s[21].u.ks1 )
  );
  g_and \s[21].u.u_m00  (
    .a(\s[21].u.q0 ),
    .b(x0[21]),
    .y(\s[21].u.m00 )
  );
  g_and \s[21].u.u_m01  (
    .a(\s[21].u.q1 ),
    .b(x0[21]),
    .y(\s[21].u.m01 )
  );
  g_and \s[21].u.u_m02  (
    .a(\s[21].u.q2 ),
    .b(x0[21]),
    .y(\s[21].u.m02 )
  );
  g_and \s[21].u.u_m10  (
    .a(\s[21].u.q0 ),
    .b(x1[21]),
    .y(\s[21].u.m10 )
  );
  g_and \s[21].u.u_m11  (
    .a(\s[21].u.q1 ),
    .b(x1[21]),
    .y(\s[21].u.m11 )
  );
  g_and \s[21].u.u_m12  (
    .a(\s[21].u.q2 ),
    .b(x1[21]),
    .y(\s[21].u.m12 )
  );
  g_nor \s[21].u.u_mcf  (
    .a(\s[20].u.ct ),
    .b(\s[21].u.mct ),
    .y(\s[21].u.mcf )
  );
  g_nor \s[21].u.u_mct  (
    .a(\s[20].u.cf ),
    .b(\s[21].u.mcf ),
    .y(\s[21].u.mct )
  );
  g_nor \s[21].u.u_msf  (
    .a(\s[21].u.st ),
    .b(\s[21].u.mst ),
    .y(\s[21].u.msf )
  );
  g_nor \s[21].u.u_mst  (
    .a(\s[21].u.sf ),
    .b(\s[21].u.msf ),
    .y(\s[21].u.mst )
  );
  g_nor4 \s[21].u.u_q0  (
    .a(\s[21].u.t1 ),
    .b(\s[21].u.t2 ),
    .c(\s[21].u.q1 ),
    .d(\s[21].u.q2 ),
    .y(\s[21].u.q0 )
  );
  g_nor4 \s[21].u.u_q1  (
    .a(\s[21].u.t0 ),
    .b(\s[21].u.t2 ),
    .c(\s[21].u.q0 ),
    .d(\s[21].u.q2 ),
    .y(\s[21].u.q1 )
  );
  g_nor4 \s[21].u.u_q2  (
    .a(\s[21].u.t0 ),
    .b(\s[21].u.t1 ),
    .c(\s[21].u.q0 ),
    .d(\s[21].u.q1 ),
    .y(\s[21].u.q2 )
  );
  g_or \s[21].u.u_sf  (
    .a(\s[21].u.sf0 ),
    .b(\s[21].u.sf1 ),
    .y(\s[21].u.sf )
  );
  g_or \s[21].u.u_sf0  (
    .a(\s[21].u.m00 ),
    .b(\s[21].u.m02 ),
    .y(\s[21].u.sf0 )
  );
  g_or \s[21].u.u_sf1  (
    .a(\s[21].u.m11 ),
    .b(\s[20].u.y0 ),
    .y(\s[21].u.sf1 )
  );
  g_or \s[21].u.u_st  (
    .a(\s[21].u.st0 ),
    .b(\s[21].u.st1 ),
    .y(\s[21].u.st )
  );
  g_or \s[21].u.u_st0  (
    .a(\s[21].u.m01 ),
    .b(\s[21].u.m10 ),
    .y(\s[21].u.st0 )
  );
  g_or \s[21].u.u_st1  (
    .a(\s[21].u.m12 ),
    .b(\s[20].u.zt ),
    .y(\s[21].u.st1 )
  );
  g_and \s[21].u.u_t0  (
    .a(\s[21].u.tsf ),
    .b(\s[21].u.mcf ),
    .y(\s[21].u.t0 )
  );
  g_or \s[21].u.u_t1  (
    .a(\s[21].u.t1r ),
    .b(\s[21].u.t1b ),
    .y(\s[21].u.t1 )
  );
  g_and \s[21].u.u_t1a  (
    .a(\s[21].u.tst ),
    .b(\s[21].u.mcf ),
    .y(\s[21].u.t1a )
  );
  g_and \s[21].u.u_t1b  (
    .a(\s[21].u.tsf ),
    .b(\s[21].u.mct ),
    .y(\s[21].u.t1b )
  );
  g_or \s[21].u.u_t1r  (
    .a(\s[21].u.t1a ),
    .b(rst),
    .y(\s[21].u.t1r )
  );
  g_and \s[21].u.u_t2  (
    .a(\s[21].u.tst ),
    .b(\s[21].u.mct ),
    .y(\s[21].u.t2 )
  );
  g_nor3 \s[21].u.u_tr  (
    .a(\s[21].u.dnb ),
    .b(\s[21].u.wm ),
    .c(dbl),
    .y(\s[21].u.tr )
  );
  g_and \s[21].u.u_tsf  (
    .a(\s[21].u.msf ),
    .b(\s[21].u.tr ),
    .y(\s[21].u.tsf )
  );
  g_and \s[21].u.u_tst  (
    .a(\s[21].u.mst ),
    .b(\s[21].u.tr ),
    .y(\s[21].u.tst )
  );
  c2 \s[21].u.u_wm  (
    .a(\s[21].u.ks ),
    .b(\s[21].u.kc ),
    .q(\s[21].u.wm )
  );
  g_or \s[21].u.u_wq  (
    .a(\s[21].u.k01 ),
    .b(\s[21].u.k2 ),
    .y(\s[21].u.wq )
  );
  g_and \s[21].u.u_y0  (
    .a(\s[21].u.q0 ),
    .b(dbl),
    .y(\s[21].u.y0 )
  );
  g_and \s[21].u.u_y1  (
    .a(\s[21].u.q1 ),
    .b(dbl),
    .y(\s[21].u.y1 )
  );
  g_and \s[21].u.u_y2  (
    .a(\s[21].u.q2 ),
    .b(dbl),
    .y(\s[21].u.y2 )
  );
  g_or \s[21].u.u_zt  (
    .a(\s[21].u.y1 ),
    .b(\s[21].u.y2 ),
    .y(\s[21].u.zt )
  );
  g_or \s[22].u.u_cf  (
    .a(\s[22].u.cf0 ),
    .b(\s[22].u.cf2 ),
    .y(\s[22].u.cf )
  );
  g_or \s[22].u.u_cf0  (
    .a(\s[22].u.m00 ),
    .b(\s[22].u.m01 ),
    .y(\s[22].u.cf0 )
  );
  g_or \s[22].u.u_cf1  (
    .a(\s[22].u.y0 ),
    .b(\s[22].u.y1 ),
    .y(\s[22].u.cf1 )
  );
  g_or \s[22].u.u_cf2  (
    .a(\s[22].u.m10 ),
    .b(\s[22].u.cf1 ),
    .y(\s[22].u.cf2 )
  );
  g_or \s[22].u.u_ct  (
    .a(\s[22].u.ct0 ),
    .b(\s[22].u.ct1 ),
    .y(\s[22].u.ct )
  );
  g_or \s[22].u.u_ct0  (
    .a(\s[22].u.m02 ),
    .b(\s[22].u.m11 ),
    .y(\s[22].u.ct0 )
  );
  g_or \s[22].u.u_ct1  (
    .a(\s[22].u.m12 ),
    .b(\s[22].u.y2 ),
    .y(\s[22].u.ct1 )
  );
  g_or \s[22].u.u_dn  (
    .a(\s[22].u.done ),
    .b(\s[22].u.wq ),
    .y(\s[22].u.dn )
  );
  g_nor \s[22].u.u_dnb  (
    .a(\s[22].u.wm ),
    .b(\s[22].u.done ),
    .y(\s[22].u.dnb )
  );
  g_nor \s[22].u.u_done  (
    .a(\s[22].u.wq ),
    .b(\s[22].u.dnb ),
    .y(\s[22].u.done )
  );
  g_and \s[22].u.u_k0  (
    .a(\s[22].u.t0 ),
    .b(\s[22].u.q0 ),
    .y(\s[22].u.k0 )
  );
  g_or \s[22].u.u_k01  (
    .a(\s[22].u.k0 ),
    .b(\s[22].u.k1 ),
    .y(\s[22].u.k01 )
  );
  g_and \s[22].u.u_k1  (
    .a(\s[22].u.t1 ),
    .b(\s[22].u.q1 ),
    .y(\s[22].u.k1 )
  );
  g_and \s[22].u.u_k2  (
    .a(\s[22].u.t2 ),
    .b(\s[22].u.q2 ),
    .y(\s[22].u.k2 )
  );
  g_or \s[22].u.u_kc  (
    .a(\s[22].u.kc0 ),
    .b(\s[22].u.kc1 ),
    .y(\s[22].u.kc )
  );
  g_and \s[22].u.u_kc0  (
    .a(\s[21].u.ct ),
    .b(\s[22].u.mct ),
    .y(\s[22].u.kc0 )
  );
  g_and \s[22].u.u_kc1  (
    .a(\s[21].u.cf ),
    .b(\s[22].u.mcf ),
    .y(\s[22].u.kc1 )
  );
  g_or \s[22].u.u_ks  (
    .a(\s[22].u.ks0 ),
    .b(\s[22].u.ks1 ),
    .y(\s[22].u.ks )
  );
  g_and \s[22].u.u_ks0  (
    .a(\s[22].u.st ),
    .b(\s[22].u.mst ),
    .y(\s[22].u.ks0 )
  );
  g_and \s[22].u.u_ks1  (
    .a(\s[22].u.sf ),
    .b(\s[22].u.msf ),
    .y(\s[22].u.ks1 )
  );
  g_and \s[22].u.u_m00  (
    .a(\s[22].u.q0 ),
    .b(x0[22]),
    .y(\s[22].u.m00 )
  );
  g_and \s[22].u.u_m01  (
    .a(\s[22].u.q1 ),
    .b(x0[22]),
    .y(\s[22].u.m01 )
  );
  g_and \s[22].u.u_m02  (
    .a(\s[22].u.q2 ),
    .b(x0[22]),
    .y(\s[22].u.m02 )
  );
  g_and \s[22].u.u_m10  (
    .a(\s[22].u.q0 ),
    .b(x1[22]),
    .y(\s[22].u.m10 )
  );
  g_and \s[22].u.u_m11  (
    .a(\s[22].u.q1 ),
    .b(x1[22]),
    .y(\s[22].u.m11 )
  );
  g_and \s[22].u.u_m12  (
    .a(\s[22].u.q2 ),
    .b(x1[22]),
    .y(\s[22].u.m12 )
  );
  g_nor \s[22].u.u_mcf  (
    .a(\s[21].u.ct ),
    .b(\s[22].u.mct ),
    .y(\s[22].u.mcf )
  );
  g_nor \s[22].u.u_mct  (
    .a(\s[21].u.cf ),
    .b(\s[22].u.mcf ),
    .y(\s[22].u.mct )
  );
  g_nor \s[22].u.u_msf  (
    .a(\s[22].u.st ),
    .b(\s[22].u.mst ),
    .y(\s[22].u.msf )
  );
  g_nor \s[22].u.u_mst  (
    .a(\s[22].u.sf ),
    .b(\s[22].u.msf ),
    .y(\s[22].u.mst )
  );
  g_nor4 \s[22].u.u_q0  (
    .a(\s[22].u.t1 ),
    .b(\s[22].u.t2 ),
    .c(\s[22].u.q1 ),
    .d(\s[22].u.q2 ),
    .y(\s[22].u.q0 )
  );
  g_nor4 \s[22].u.u_q1  (
    .a(\s[22].u.t0 ),
    .b(\s[22].u.t2 ),
    .c(\s[22].u.q0 ),
    .d(\s[22].u.q2 ),
    .y(\s[22].u.q1 )
  );
  g_nor4 \s[22].u.u_q2  (
    .a(\s[22].u.t0 ),
    .b(\s[22].u.t1 ),
    .c(\s[22].u.q0 ),
    .d(\s[22].u.q1 ),
    .y(\s[22].u.q2 )
  );
  g_or \s[22].u.u_sf  (
    .a(\s[22].u.sf0 ),
    .b(\s[22].u.sf1 ),
    .y(\s[22].u.sf )
  );
  g_or \s[22].u.u_sf0  (
    .a(\s[22].u.m00 ),
    .b(\s[22].u.m02 ),
    .y(\s[22].u.sf0 )
  );
  g_or \s[22].u.u_sf1  (
    .a(\s[22].u.m11 ),
    .b(\s[21].u.y0 ),
    .y(\s[22].u.sf1 )
  );
  g_or \s[22].u.u_st  (
    .a(\s[22].u.st0 ),
    .b(\s[22].u.st1 ),
    .y(\s[22].u.st )
  );
  g_or \s[22].u.u_st0  (
    .a(\s[22].u.m01 ),
    .b(\s[22].u.m10 ),
    .y(\s[22].u.st0 )
  );
  g_or \s[22].u.u_st1  (
    .a(\s[22].u.m12 ),
    .b(\s[21].u.zt ),
    .y(\s[22].u.st1 )
  );
  g_and \s[22].u.u_t0  (
    .a(\s[22].u.tsf ),
    .b(\s[22].u.mcf ),
    .y(\s[22].u.t0 )
  );
  g_or \s[22].u.u_t1  (
    .a(\s[22].u.t1r ),
    .b(\s[22].u.t1b ),
    .y(\s[22].u.t1 )
  );
  g_and \s[22].u.u_t1a  (
    .a(\s[22].u.tst ),
    .b(\s[22].u.mcf ),
    .y(\s[22].u.t1a )
  );
  g_and \s[22].u.u_t1b  (
    .a(\s[22].u.tsf ),
    .b(\s[22].u.mct ),
    .y(\s[22].u.t1b )
  );
  g_or \s[22].u.u_t1r  (
    .a(\s[22].u.t1a ),
    .b(rst),
    .y(\s[22].u.t1r )
  );
  g_and \s[22].u.u_t2  (
    .a(\s[22].u.tst ),
    .b(\s[22].u.mct ),
    .y(\s[22].u.t2 )
  );
  g_nor3 \s[22].u.u_tr  (
    .a(\s[22].u.dnb ),
    .b(\s[22].u.wm ),
    .c(dbl),
    .y(\s[22].u.tr )
  );
  g_and \s[22].u.u_tsf  (
    .a(\s[22].u.msf ),
    .b(\s[22].u.tr ),
    .y(\s[22].u.tsf )
  );
  g_and \s[22].u.u_tst  (
    .a(\s[22].u.mst ),
    .b(\s[22].u.tr ),
    .y(\s[22].u.tst )
  );
  c2 \s[22].u.u_wm  (
    .a(\s[22].u.ks ),
    .b(\s[22].u.kc ),
    .q(\s[22].u.wm )
  );
  g_or \s[22].u.u_wq  (
    .a(\s[22].u.k01 ),
    .b(\s[22].u.k2 ),
    .y(\s[22].u.wq )
  );
  g_and \s[22].u.u_y0  (
    .a(\s[22].u.q0 ),
    .b(dbl),
    .y(\s[22].u.y0 )
  );
  g_and \s[22].u.u_y1  (
    .a(\s[22].u.q1 ),
    .b(dbl),
    .y(\s[22].u.y1 )
  );
  g_and \s[22].u.u_y2  (
    .a(\s[22].u.q2 ),
    .b(dbl),
    .y(\s[22].u.y2 )
  );
  g_or \s[22].u.u_zt  (
    .a(\s[22].u.y1 ),
    .b(\s[22].u.y2 ),
    .y(\s[22].u.zt )
  );
  g_or \s[23].u.u_cf  (
    .a(\s[23].u.cf0 ),
    .b(\s[23].u.cf2 ),
    .y(\s[23].u.cf )
  );
  g_or \s[23].u.u_cf0  (
    .a(\s[23].u.m00 ),
    .b(\s[23].u.m01 ),
    .y(\s[23].u.cf0 )
  );
  g_or \s[23].u.u_cf1  (
    .a(\s[23].u.y0 ),
    .b(\s[23].u.y1 ),
    .y(\s[23].u.cf1 )
  );
  g_or \s[23].u.u_cf2  (
    .a(\s[23].u.m10 ),
    .b(\s[23].u.cf1 ),
    .y(\s[23].u.cf2 )
  );
  g_or \s[23].u.u_ct  (
    .a(\s[23].u.ct0 ),
    .b(\s[23].u.ct1 ),
    .y(\s[23].u.ct )
  );
  g_or \s[23].u.u_ct0  (
    .a(\s[23].u.m02 ),
    .b(\s[23].u.m11 ),
    .y(\s[23].u.ct0 )
  );
  g_or \s[23].u.u_ct1  (
    .a(\s[23].u.m12 ),
    .b(\s[23].u.y2 ),
    .y(\s[23].u.ct1 )
  );
  g_or \s[23].u.u_dn  (
    .a(\s[23].u.done ),
    .b(\s[23].u.wq ),
    .y(\s[23].u.dn )
  );
  g_nor \s[23].u.u_dnb  (
    .a(\s[23].u.wm ),
    .b(\s[23].u.done ),
    .y(\s[23].u.dnb )
  );
  g_nor \s[23].u.u_done  (
    .a(\s[23].u.wq ),
    .b(\s[23].u.dnb ),
    .y(\s[23].u.done )
  );
  g_and \s[23].u.u_k0  (
    .a(\s[23].u.t0 ),
    .b(\s[23].u.q0 ),
    .y(\s[23].u.k0 )
  );
  g_or \s[23].u.u_k01  (
    .a(\s[23].u.k0 ),
    .b(\s[23].u.k1 ),
    .y(\s[23].u.k01 )
  );
  g_and \s[23].u.u_k1  (
    .a(\s[23].u.t1 ),
    .b(\s[23].u.q1 ),
    .y(\s[23].u.k1 )
  );
  g_and \s[23].u.u_k2  (
    .a(\s[23].u.t2 ),
    .b(\s[23].u.q2 ),
    .y(\s[23].u.k2 )
  );
  g_or \s[23].u.u_kc  (
    .a(\s[23].u.kc0 ),
    .b(\s[23].u.kc1 ),
    .y(\s[23].u.kc )
  );
  g_and \s[23].u.u_kc0  (
    .a(\s[22].u.ct ),
    .b(\s[23].u.mct ),
    .y(\s[23].u.kc0 )
  );
  g_and \s[23].u.u_kc1  (
    .a(\s[22].u.cf ),
    .b(\s[23].u.mcf ),
    .y(\s[23].u.kc1 )
  );
  g_or \s[23].u.u_ks  (
    .a(\s[23].u.ks0 ),
    .b(\s[23].u.ks1 ),
    .y(\s[23].u.ks )
  );
  g_and \s[23].u.u_ks0  (
    .a(\s[23].u.st ),
    .b(\s[23].u.mst ),
    .y(\s[23].u.ks0 )
  );
  g_and \s[23].u.u_ks1  (
    .a(\s[23].u.sf ),
    .b(\s[23].u.msf ),
    .y(\s[23].u.ks1 )
  );
  g_and \s[23].u.u_m00  (
    .a(\s[23].u.q0 ),
    .b(x0[23]),
    .y(\s[23].u.m00 )
  );
  g_and \s[23].u.u_m01  (
    .a(\s[23].u.q1 ),
    .b(x0[23]),
    .y(\s[23].u.m01 )
  );
  g_and \s[23].u.u_m02  (
    .a(\s[23].u.q2 ),
    .b(x0[23]),
    .y(\s[23].u.m02 )
  );
  g_and \s[23].u.u_m10  (
    .a(\s[23].u.q0 ),
    .b(x1[23]),
    .y(\s[23].u.m10 )
  );
  g_and \s[23].u.u_m11  (
    .a(\s[23].u.q1 ),
    .b(x1[23]),
    .y(\s[23].u.m11 )
  );
  g_and \s[23].u.u_m12  (
    .a(\s[23].u.q2 ),
    .b(x1[23]),
    .y(\s[23].u.m12 )
  );
  g_nor \s[23].u.u_mcf  (
    .a(\s[22].u.ct ),
    .b(\s[23].u.mct ),
    .y(\s[23].u.mcf )
  );
  g_nor \s[23].u.u_mct  (
    .a(\s[22].u.cf ),
    .b(\s[23].u.mcf ),
    .y(\s[23].u.mct )
  );
  g_nor \s[23].u.u_msf  (
    .a(\s[23].u.st ),
    .b(\s[23].u.mst ),
    .y(\s[23].u.msf )
  );
  g_nor \s[23].u.u_mst  (
    .a(\s[23].u.sf ),
    .b(\s[23].u.msf ),
    .y(\s[23].u.mst )
  );
  g_nor4 \s[23].u.u_q0  (
    .a(\s[23].u.t1 ),
    .b(\s[23].u.t2 ),
    .c(\s[23].u.q1 ),
    .d(\s[23].u.q2 ),
    .y(\s[23].u.q0 )
  );
  g_nor4 \s[23].u.u_q1  (
    .a(\s[23].u.t0 ),
    .b(\s[23].u.t2 ),
    .c(\s[23].u.q0 ),
    .d(\s[23].u.q2 ),
    .y(\s[23].u.q1 )
  );
  g_nor4 \s[23].u.u_q2  (
    .a(\s[23].u.t0 ),
    .b(\s[23].u.t1 ),
    .c(\s[23].u.q0 ),
    .d(\s[23].u.q1 ),
    .y(\s[23].u.q2 )
  );
  g_or \s[23].u.u_sf  (
    .a(\s[23].u.sf0 ),
    .b(\s[23].u.sf1 ),
    .y(\s[23].u.sf )
  );
  g_or \s[23].u.u_sf0  (
    .a(\s[23].u.m00 ),
    .b(\s[23].u.m02 ),
    .y(\s[23].u.sf0 )
  );
  g_or \s[23].u.u_sf1  (
    .a(\s[23].u.m11 ),
    .b(\s[22].u.y0 ),
    .y(\s[23].u.sf1 )
  );
  g_or \s[23].u.u_st  (
    .a(\s[23].u.st0 ),
    .b(\s[23].u.st1 ),
    .y(\s[23].u.st )
  );
  g_or \s[23].u.u_st0  (
    .a(\s[23].u.m01 ),
    .b(\s[23].u.m10 ),
    .y(\s[23].u.st0 )
  );
  g_or \s[23].u.u_st1  (
    .a(\s[23].u.m12 ),
    .b(\s[22].u.zt ),
    .y(\s[23].u.st1 )
  );
  g_and \s[23].u.u_t0  (
    .a(\s[23].u.tsf ),
    .b(\s[23].u.mcf ),
    .y(\s[23].u.t0 )
  );
  g_or \s[23].u.u_t1  (
    .a(\s[23].u.t1r ),
    .b(\s[23].u.t1b ),
    .y(\s[23].u.t1 )
  );
  g_and \s[23].u.u_t1a  (
    .a(\s[23].u.tst ),
    .b(\s[23].u.mcf ),
    .y(\s[23].u.t1a )
  );
  g_and \s[23].u.u_t1b  (
    .a(\s[23].u.tsf ),
    .b(\s[23].u.mct ),
    .y(\s[23].u.t1b )
  );
  g_or \s[23].u.u_t1r  (
    .a(\s[23].u.t1a ),
    .b(rst),
    .y(\s[23].u.t1r )
  );
  g_and \s[23].u.u_t2  (
    .a(\s[23].u.tst ),
    .b(\s[23].u.mct ),
    .y(\s[23].u.t2 )
  );
  g_nor3 \s[23].u.u_tr  (
    .a(\s[23].u.dnb ),
    .b(\s[23].u.wm ),
    .c(dbl),
    .y(\s[23].u.tr )
  );
  g_and \s[23].u.u_tsf  (
    .a(\s[23].u.msf ),
    .b(\s[23].u.tr ),
    .y(\s[23].u.tsf )
  );
  g_and \s[23].u.u_tst  (
    .a(\s[23].u.mst ),
    .b(\s[23].u.tr ),
    .y(\s[23].u.tst )
  );
  c2 \s[23].u.u_wm  (
    .a(\s[23].u.ks ),
    .b(\s[23].u.kc ),
    .q(\s[23].u.wm )
  );
  g_or \s[23].u.u_wq  (
    .a(\s[23].u.k01 ),
    .b(\s[23].u.k2 ),
    .y(\s[23].u.wq )
  );
  g_and \s[23].u.u_y0  (
    .a(\s[23].u.q0 ),
    .b(dbl),
    .y(\s[23].u.y0 )
  );
  g_and \s[23].u.u_y1  (
    .a(\s[23].u.q1 ),
    .b(dbl),
    .y(\s[23].u.y1 )
  );
  g_and \s[23].u.u_y2  (
    .a(\s[23].u.q2 ),
    .b(dbl),
    .y(\s[23].u.y2 )
  );
  g_or \s[23].u.u_zt  (
    .a(\s[23].u.y1 ),
    .b(\s[23].u.y2 ),
    .y(\s[23].u.zt )
  );
  g_or \s[24].u.u_cf  (
    .a(\s[24].u.cf0 ),
    .b(\s[24].u.cf2 ),
    .y(\s[24].u.cf )
  );
  g_or \s[24].u.u_cf0  (
    .a(\s[24].u.m00 ),
    .b(\s[24].u.m01 ),
    .y(\s[24].u.cf0 )
  );
  g_or \s[24].u.u_cf1  (
    .a(\s[24].u.y0 ),
    .b(\s[24].u.y1 ),
    .y(\s[24].u.cf1 )
  );
  g_or \s[24].u.u_cf2  (
    .a(\s[24].u.m10 ),
    .b(\s[24].u.cf1 ),
    .y(\s[24].u.cf2 )
  );
  g_or \s[24].u.u_ct  (
    .a(\s[24].u.ct0 ),
    .b(\s[24].u.ct1 ),
    .y(\s[24].u.ct )
  );
  g_or \s[24].u.u_ct0  (
    .a(\s[24].u.m02 ),
    .b(\s[24].u.m11 ),
    .y(\s[24].u.ct0 )
  );
  g_or \s[24].u.u_ct1  (
    .a(\s[24].u.m12 ),
    .b(\s[24].u.y2 ),
    .y(\s[24].u.ct1 )
  );
  g_or \s[24].u.u_dn  (
    .a(\s[24].u.done ),
    .b(\s[24].u.wq ),
    .y(\s[24].u.dn )
  );
  g_nor \s[24].u.u_dnb  (
    .a(\s[24].u.wm ),
    .b(\s[24].u.done ),
    .y(\s[24].u.dnb )
  );
  g_nor \s[24].u.u_done  (
    .a(\s[24].u.wq ),
    .b(\s[24].u.dnb ),
    .y(\s[24].u.done )
  );
  g_and \s[24].u.u_k0  (
    .a(\s[24].u.t0 ),
    .b(\s[24].u.q0 ),
    .y(\s[24].u.k0 )
  );
  g_or \s[24].u.u_k01  (
    .a(\s[24].u.k0 ),
    .b(\s[24].u.k1 ),
    .y(\s[24].u.k01 )
  );
  g_and \s[24].u.u_k1  (
    .a(\s[24].u.t1 ),
    .b(\s[24].u.q1 ),
    .y(\s[24].u.k1 )
  );
  g_and \s[24].u.u_k2  (
    .a(\s[24].u.t2 ),
    .b(\s[24].u.q2 ),
    .y(\s[24].u.k2 )
  );
  g_or \s[24].u.u_kc  (
    .a(\s[24].u.kc0 ),
    .b(\s[24].u.kc1 ),
    .y(\s[24].u.kc )
  );
  g_and \s[24].u.u_kc0  (
    .a(\s[23].u.ct ),
    .b(\s[24].u.mct ),
    .y(\s[24].u.kc0 )
  );
  g_and \s[24].u.u_kc1  (
    .a(\s[23].u.cf ),
    .b(\s[24].u.mcf ),
    .y(\s[24].u.kc1 )
  );
  g_or \s[24].u.u_ks  (
    .a(\s[24].u.ks0 ),
    .b(\s[24].u.ks1 ),
    .y(\s[24].u.ks )
  );
  g_and \s[24].u.u_ks0  (
    .a(\s[24].u.st ),
    .b(\s[24].u.mst ),
    .y(\s[24].u.ks0 )
  );
  g_and \s[24].u.u_ks1  (
    .a(\s[24].u.sf ),
    .b(\s[24].u.msf ),
    .y(\s[24].u.ks1 )
  );
  g_and \s[24].u.u_m00  (
    .a(\s[24].u.q0 ),
    .b(x0[24]),
    .y(\s[24].u.m00 )
  );
  g_and \s[24].u.u_m01  (
    .a(\s[24].u.q1 ),
    .b(x0[24]),
    .y(\s[24].u.m01 )
  );
  g_and \s[24].u.u_m02  (
    .a(\s[24].u.q2 ),
    .b(x0[24]),
    .y(\s[24].u.m02 )
  );
  g_and \s[24].u.u_m10  (
    .a(\s[24].u.q0 ),
    .b(x1[24]),
    .y(\s[24].u.m10 )
  );
  g_and \s[24].u.u_m11  (
    .a(\s[24].u.q1 ),
    .b(x1[24]),
    .y(\s[24].u.m11 )
  );
  g_and \s[24].u.u_m12  (
    .a(\s[24].u.q2 ),
    .b(x1[24]),
    .y(\s[24].u.m12 )
  );
  g_nor \s[24].u.u_mcf  (
    .a(\s[23].u.ct ),
    .b(\s[24].u.mct ),
    .y(\s[24].u.mcf )
  );
  g_nor \s[24].u.u_mct  (
    .a(\s[23].u.cf ),
    .b(\s[24].u.mcf ),
    .y(\s[24].u.mct )
  );
  g_nor \s[24].u.u_msf  (
    .a(\s[24].u.st ),
    .b(\s[24].u.mst ),
    .y(\s[24].u.msf )
  );
  g_nor \s[24].u.u_mst  (
    .a(\s[24].u.sf ),
    .b(\s[24].u.msf ),
    .y(\s[24].u.mst )
  );
  g_nor4 \s[24].u.u_q0  (
    .a(\s[24].u.t1 ),
    .b(\s[24].u.t2 ),
    .c(\s[24].u.q1 ),
    .d(\s[24].u.q2 ),
    .y(\s[24].u.q0 )
  );
  g_nor4 \s[24].u.u_q1  (
    .a(\s[24].u.t0 ),
    .b(\s[24].u.t2 ),
    .c(\s[24].u.q0 ),
    .d(\s[24].u.q2 ),
    .y(\s[24].u.q1 )
  );
  g_nor4 \s[24].u.u_q2  (
    .a(\s[24].u.t0 ),
    .b(\s[24].u.t1 ),
    .c(\s[24].u.q0 ),
    .d(\s[24].u.q1 ),
    .y(\s[24].u.q2 )
  );
  g_or \s[24].u.u_sf  (
    .a(\s[24].u.sf0 ),
    .b(\s[24].u.sf1 ),
    .y(\s[24].u.sf )
  );
  g_or \s[24].u.u_sf0  (
    .a(\s[24].u.m00 ),
    .b(\s[24].u.m02 ),
    .y(\s[24].u.sf0 )
  );
  g_or \s[24].u.u_sf1  (
    .a(\s[24].u.m11 ),
    .b(\s[23].u.y0 ),
    .y(\s[24].u.sf1 )
  );
  g_or \s[24].u.u_st  (
    .a(\s[24].u.st0 ),
    .b(\s[24].u.st1 ),
    .y(\s[24].u.st )
  );
  g_or \s[24].u.u_st0  (
    .a(\s[24].u.m01 ),
    .b(\s[24].u.m10 ),
    .y(\s[24].u.st0 )
  );
  g_or \s[24].u.u_st1  (
    .a(\s[24].u.m12 ),
    .b(\s[23].u.zt ),
    .y(\s[24].u.st1 )
  );
  g_and \s[24].u.u_t0  (
    .a(\s[24].u.tsf ),
    .b(\s[24].u.mcf ),
    .y(\s[24].u.t0 )
  );
  g_or \s[24].u.u_t1  (
    .a(\s[24].u.t1r ),
    .b(\s[24].u.t1b ),
    .y(\s[24].u.t1 )
  );
  g_and \s[24].u.u_t1a  (
    .a(\s[24].u.tst ),
    .b(\s[24].u.mcf ),
    .y(\s[24].u.t1a )
  );
  g_and \s[24].u.u_t1b  (
    .a(\s[24].u.tsf ),
    .b(\s[24].u.mct ),
    .y(\s[24].u.t1b )
  );
  g_or \s[24].u.u_t1r  (
    .a(\s[24].u.t1a ),
    .b(rst),
    .y(\s[24].u.t1r )
  );
  g_and \s[24].u.u_t2  (
    .a(\s[24].u.tst ),
    .b(\s[24].u.mct ),
    .y(\s[24].u.t2 )
  );
  g_nor3 \s[24].u.u_tr  (
    .a(\s[24].u.dnb ),
    .b(\s[24].u.wm ),
    .c(dbl),
    .y(\s[24].u.tr )
  );
  g_and \s[24].u.u_tsf  (
    .a(\s[24].u.msf ),
    .b(\s[24].u.tr ),
    .y(\s[24].u.tsf )
  );
  g_and \s[24].u.u_tst  (
    .a(\s[24].u.mst ),
    .b(\s[24].u.tr ),
    .y(\s[24].u.tst )
  );
  c2 \s[24].u.u_wm  (
    .a(\s[24].u.ks ),
    .b(\s[24].u.kc ),
    .q(\s[24].u.wm )
  );
  g_or \s[24].u.u_wq  (
    .a(\s[24].u.k01 ),
    .b(\s[24].u.k2 ),
    .y(\s[24].u.wq )
  );
  g_and \s[24].u.u_y0  (
    .a(\s[24].u.q0 ),
    .b(dbl),
    .y(\s[24].u.y0 )
  );
  g_and \s[24].u.u_y1  (
    .a(\s[24].u.q1 ),
    .b(dbl),
    .y(\s[24].u.y1 )
  );
  g_and \s[24].u.u_y2  (
    .a(\s[24].u.q2 ),
    .b(dbl),
    .y(\s[24].u.y2 )
  );
  g_or \s[24].u.u_zt  (
    .a(\s[24].u.y1 ),
    .b(\s[24].u.y2 ),
    .y(\s[24].u.zt )
  );
  g_or \s[25].u.u_cf  (
    .a(\s[25].u.cf0 ),
    .b(\s[25].u.cf2 ),
    .y(\s[25].u.cf )
  );
  g_or \s[25].u.u_cf0  (
    .a(\s[25].u.m00 ),
    .b(\s[25].u.m01 ),
    .y(\s[25].u.cf0 )
  );
  g_or \s[25].u.u_cf1  (
    .a(\s[25].u.y0 ),
    .b(\s[25].u.y1 ),
    .y(\s[25].u.cf1 )
  );
  g_or \s[25].u.u_cf2  (
    .a(\s[25].u.m10 ),
    .b(\s[25].u.cf1 ),
    .y(\s[25].u.cf2 )
  );
  g_or \s[25].u.u_ct  (
    .a(\s[25].u.ct0 ),
    .b(\s[25].u.ct1 ),
    .y(\s[25].u.ct )
  );
  g_or \s[25].u.u_ct0  (
    .a(\s[25].u.m02 ),
    .b(\s[25].u.m11 ),
    .y(\s[25].u.ct0 )
  );
  g_or \s[25].u.u_ct1  (
    .a(\s[25].u.m12 ),
    .b(\s[25].u.y2 ),
    .y(\s[25].u.ct1 )
  );
  g_or \s[25].u.u_dn  (
    .a(\s[25].u.done ),
    .b(\s[25].u.wq ),
    .y(\s[25].u.dn )
  );
  g_nor \s[25].u.u_dnb  (
    .a(\s[25].u.wm ),
    .b(\s[25].u.done ),
    .y(\s[25].u.dnb )
  );
  g_nor \s[25].u.u_done  (
    .a(\s[25].u.wq ),
    .b(\s[25].u.dnb ),
    .y(\s[25].u.done )
  );
  g_and \s[25].u.u_k0  (
    .a(\s[25].u.t0 ),
    .b(\s[25].u.q0 ),
    .y(\s[25].u.k0 )
  );
  g_or \s[25].u.u_k01  (
    .a(\s[25].u.k0 ),
    .b(\s[25].u.k1 ),
    .y(\s[25].u.k01 )
  );
  g_and \s[25].u.u_k1  (
    .a(\s[25].u.t1 ),
    .b(\s[25].u.q1 ),
    .y(\s[25].u.k1 )
  );
  g_and \s[25].u.u_k2  (
    .a(\s[25].u.t2 ),
    .b(\s[25].u.q2 ),
    .y(\s[25].u.k2 )
  );
  g_or \s[25].u.u_kc  (
    .a(\s[25].u.kc0 ),
    .b(\s[25].u.kc1 ),
    .y(\s[25].u.kc )
  );
  g_and \s[25].u.u_kc0  (
    .a(\s[24].u.ct ),
    .b(\s[25].u.mct ),
    .y(\s[25].u.kc0 )
  );
  g_and \s[25].u.u_kc1  (
    .a(\s[24].u.cf ),
    .b(\s[25].u.mcf ),
    .y(\s[25].u.kc1 )
  );
  g_or \s[25].u.u_ks  (
    .a(\s[25].u.ks0 ),
    .b(\s[25].u.ks1 ),
    .y(\s[25].u.ks )
  );
  g_and \s[25].u.u_ks0  (
    .a(\s[25].u.st ),
    .b(\s[25].u.mst ),
    .y(\s[25].u.ks0 )
  );
  g_and \s[25].u.u_ks1  (
    .a(\s[25].u.sf ),
    .b(\s[25].u.msf ),
    .y(\s[25].u.ks1 )
  );
  g_and \s[25].u.u_m00  (
    .a(\s[25].u.q0 ),
    .b(x0[25]),
    .y(\s[25].u.m00 )
  );
  g_and \s[25].u.u_m01  (
    .a(\s[25].u.q1 ),
    .b(x0[25]),
    .y(\s[25].u.m01 )
  );
  g_and \s[25].u.u_m02  (
    .a(\s[25].u.q2 ),
    .b(x0[25]),
    .y(\s[25].u.m02 )
  );
  g_and \s[25].u.u_m10  (
    .a(\s[25].u.q0 ),
    .b(x1[25]),
    .y(\s[25].u.m10 )
  );
  g_and \s[25].u.u_m11  (
    .a(\s[25].u.q1 ),
    .b(x1[25]),
    .y(\s[25].u.m11 )
  );
  g_and \s[25].u.u_m12  (
    .a(\s[25].u.q2 ),
    .b(x1[25]),
    .y(\s[25].u.m12 )
  );
  g_nor \s[25].u.u_mcf  (
    .a(\s[24].u.ct ),
    .b(\s[25].u.mct ),
    .y(\s[25].u.mcf )
  );
  g_nor \s[25].u.u_mct  (
    .a(\s[24].u.cf ),
    .b(\s[25].u.mcf ),
    .y(\s[25].u.mct )
  );
  g_nor \s[25].u.u_msf  (
    .a(\s[25].u.st ),
    .b(\s[25].u.mst ),
    .y(\s[25].u.msf )
  );
  g_nor \s[25].u.u_mst  (
    .a(\s[25].u.sf ),
    .b(\s[25].u.msf ),
    .y(\s[25].u.mst )
  );
  g_nor4 \s[25].u.u_q0  (
    .a(\s[25].u.t1 ),
    .b(\s[25].u.t2 ),
    .c(\s[25].u.q1 ),
    .d(\s[25].u.q2 ),
    .y(\s[25].u.q0 )
  );
  g_nor4 \s[25].u.u_q1  (
    .a(\s[25].u.t0 ),
    .b(\s[25].u.t2 ),
    .c(\s[25].u.q0 ),
    .d(\s[25].u.q2 ),
    .y(\s[25].u.q1 )
  );
  g_nor4 \s[25].u.u_q2  (
    .a(\s[25].u.t0 ),
    .b(\s[25].u.t1 ),
    .c(\s[25].u.q0 ),
    .d(\s[25].u.q1 ),
    .y(\s[25].u.q2 )
  );
  g_or \s[25].u.u_sf  (
    .a(\s[25].u.sf0 ),
    .b(\s[25].u.sf1 ),
    .y(\s[25].u.sf )
  );
  g_or \s[25].u.u_sf0  (
    .a(\s[25].u.m00 ),
    .b(\s[25].u.m02 ),
    .y(\s[25].u.sf0 )
  );
  g_or \s[25].u.u_sf1  (
    .a(\s[25].u.m11 ),
    .b(\s[24].u.y0 ),
    .y(\s[25].u.sf1 )
  );
  g_or \s[25].u.u_st  (
    .a(\s[25].u.st0 ),
    .b(\s[25].u.st1 ),
    .y(\s[25].u.st )
  );
  g_or \s[25].u.u_st0  (
    .a(\s[25].u.m01 ),
    .b(\s[25].u.m10 ),
    .y(\s[25].u.st0 )
  );
  g_or \s[25].u.u_st1  (
    .a(\s[25].u.m12 ),
    .b(\s[24].u.zt ),
    .y(\s[25].u.st1 )
  );
  g_and \s[25].u.u_t0  (
    .a(\s[25].u.tsf ),
    .b(\s[25].u.mcf ),
    .y(\s[25].u.t0 )
  );
  g_or \s[25].u.u_t1  (
    .a(\s[25].u.t1r ),
    .b(\s[25].u.t1b ),
    .y(\s[25].u.t1 )
  );
  g_and \s[25].u.u_t1a  (
    .a(\s[25].u.tst ),
    .b(\s[25].u.mcf ),
    .y(\s[25].u.t1a )
  );
  g_and \s[25].u.u_t1b  (
    .a(\s[25].u.tsf ),
    .b(\s[25].u.mct ),
    .y(\s[25].u.t1b )
  );
  g_or \s[25].u.u_t1r  (
    .a(\s[25].u.t1a ),
    .b(rst),
    .y(\s[25].u.t1r )
  );
  g_and \s[25].u.u_t2  (
    .a(\s[25].u.tst ),
    .b(\s[25].u.mct ),
    .y(\s[25].u.t2 )
  );
  g_nor3 \s[25].u.u_tr  (
    .a(\s[25].u.dnb ),
    .b(\s[25].u.wm ),
    .c(dbl),
    .y(\s[25].u.tr )
  );
  g_and \s[25].u.u_tsf  (
    .a(\s[25].u.msf ),
    .b(\s[25].u.tr ),
    .y(\s[25].u.tsf )
  );
  g_and \s[25].u.u_tst  (
    .a(\s[25].u.mst ),
    .b(\s[25].u.tr ),
    .y(\s[25].u.tst )
  );
  c2 \s[25].u.u_wm  (
    .a(\s[25].u.ks ),
    .b(\s[25].u.kc ),
    .q(\s[25].u.wm )
  );
  g_or \s[25].u.u_wq  (
    .a(\s[25].u.k01 ),
    .b(\s[25].u.k2 ),
    .y(\s[25].u.wq )
  );
  g_and \s[25].u.u_y0  (
    .a(\s[25].u.q0 ),
    .b(dbl),
    .y(\s[25].u.y0 )
  );
  g_and \s[25].u.u_y1  (
    .a(\s[25].u.q1 ),
    .b(dbl),
    .y(\s[25].u.y1 )
  );
  g_and \s[25].u.u_y2  (
    .a(\s[25].u.q2 ),
    .b(dbl),
    .y(\s[25].u.y2 )
  );
  g_or \s[25].u.u_zt  (
    .a(\s[25].u.y1 ),
    .b(\s[25].u.y2 ),
    .y(\s[25].u.zt )
  );
  g_or \s[26].u.u_cf  (
    .a(\s[26].u.cf0 ),
    .b(\s[26].u.cf2 ),
    .y(\s[26].u.cf )
  );
  g_or \s[26].u.u_cf0  (
    .a(\s[26].u.m00 ),
    .b(\s[26].u.m01 ),
    .y(\s[26].u.cf0 )
  );
  g_or \s[26].u.u_cf1  (
    .a(\s[26].u.y0 ),
    .b(\s[26].u.y1 ),
    .y(\s[26].u.cf1 )
  );
  g_or \s[26].u.u_cf2  (
    .a(\s[26].u.m10 ),
    .b(\s[26].u.cf1 ),
    .y(\s[26].u.cf2 )
  );
  g_or \s[26].u.u_ct  (
    .a(\s[26].u.ct0 ),
    .b(\s[26].u.ct1 ),
    .y(\s[26].u.ct )
  );
  g_or \s[26].u.u_ct0  (
    .a(\s[26].u.m02 ),
    .b(\s[26].u.m11 ),
    .y(\s[26].u.ct0 )
  );
  g_or \s[26].u.u_ct1  (
    .a(\s[26].u.m12 ),
    .b(\s[26].u.y2 ),
    .y(\s[26].u.ct1 )
  );
  g_or \s[26].u.u_dn  (
    .a(\s[26].u.done ),
    .b(\s[26].u.wq ),
    .y(\s[26].u.dn )
  );
  g_nor \s[26].u.u_dnb  (
    .a(\s[26].u.wm ),
    .b(\s[26].u.done ),
    .y(\s[26].u.dnb )
  );
  g_nor \s[26].u.u_done  (
    .a(\s[26].u.wq ),
    .b(\s[26].u.dnb ),
    .y(\s[26].u.done )
  );
  g_and \s[26].u.u_k0  (
    .a(\s[26].u.t0 ),
    .b(\s[26].u.q0 ),
    .y(\s[26].u.k0 )
  );
  g_or \s[26].u.u_k01  (
    .a(\s[26].u.k0 ),
    .b(\s[26].u.k1 ),
    .y(\s[26].u.k01 )
  );
  g_and \s[26].u.u_k1  (
    .a(\s[26].u.t1 ),
    .b(\s[26].u.q1 ),
    .y(\s[26].u.k1 )
  );
  g_and \s[26].u.u_k2  (
    .a(\s[26].u.t2 ),
    .b(\s[26].u.q2 ),
    .y(\s[26].u.k2 )
  );
  g_or \s[26].u.u_kc  (
    .a(\s[26].u.kc0 ),
    .b(\s[26].u.kc1 ),
    .y(\s[26].u.kc )
  );
  g_and \s[26].u.u_kc0  (
    .a(\s[25].u.ct ),
    .b(\s[26].u.mct ),
    .y(\s[26].u.kc0 )
  );
  g_and \s[26].u.u_kc1  (
    .a(\s[25].u.cf ),
    .b(\s[26].u.mcf ),
    .y(\s[26].u.kc1 )
  );
  g_or \s[26].u.u_ks  (
    .a(\s[26].u.ks0 ),
    .b(\s[26].u.ks1 ),
    .y(\s[26].u.ks )
  );
  g_and \s[26].u.u_ks0  (
    .a(\s[26].u.st ),
    .b(\s[26].u.mst ),
    .y(\s[26].u.ks0 )
  );
  g_and \s[26].u.u_ks1  (
    .a(\s[26].u.sf ),
    .b(\s[26].u.msf ),
    .y(\s[26].u.ks1 )
  );
  g_and \s[26].u.u_m00  (
    .a(\s[26].u.q0 ),
    .b(x0[26]),
    .y(\s[26].u.m00 )
  );
  g_and \s[26].u.u_m01  (
    .a(\s[26].u.q1 ),
    .b(x0[26]),
    .y(\s[26].u.m01 )
  );
  g_and \s[26].u.u_m02  (
    .a(\s[26].u.q2 ),
    .b(x0[26]),
    .y(\s[26].u.m02 )
  );
  g_and \s[26].u.u_m10  (
    .a(\s[26].u.q0 ),
    .b(x1[26]),
    .y(\s[26].u.m10 )
  );
  g_and \s[26].u.u_m11  (
    .a(\s[26].u.q1 ),
    .b(x1[26]),
    .y(\s[26].u.m11 )
  );
  g_and \s[26].u.u_m12  (
    .a(\s[26].u.q2 ),
    .b(x1[26]),
    .y(\s[26].u.m12 )
  );
  g_nor \s[26].u.u_mcf  (
    .a(\s[25].u.ct ),
    .b(\s[26].u.mct ),
    .y(\s[26].u.mcf )
  );
  g_nor \s[26].u.u_mct  (
    .a(\s[25].u.cf ),
    .b(\s[26].u.mcf ),
    .y(\s[26].u.mct )
  );
  g_nor \s[26].u.u_msf  (
    .a(\s[26].u.st ),
    .b(\s[26].u.mst ),
    .y(\s[26].u.msf )
  );
  g_nor \s[26].u.u_mst  (
    .a(\s[26].u.sf ),
    .b(\s[26].u.msf ),
    .y(\s[26].u.mst )
  );
  g_nor4 \s[26].u.u_q0  (
    .a(\s[26].u.t1 ),
    .b(\s[26].u.t2 ),
    .c(\s[26].u.q1 ),
    .d(\s[26].u.q2 ),
    .y(\s[26].u.q0 )
  );
  g_nor4 \s[26].u.u_q1  (
    .a(\s[26].u.t0 ),
    .b(\s[26].u.t2 ),
    .c(\s[26].u.q0 ),
    .d(\s[26].u.q2 ),
    .y(\s[26].u.q1 )
  );
  g_nor4 \s[26].u.u_q2  (
    .a(\s[26].u.t0 ),
    .b(\s[26].u.t1 ),
    .c(\s[26].u.q0 ),
    .d(\s[26].u.q1 ),
    .y(\s[26].u.q2 )
  );
  g_or \s[26].u.u_sf  (
    .a(\s[26].u.sf0 ),
    .b(\s[26].u.sf1 ),
    .y(\s[26].u.sf )
  );
  g_or \s[26].u.u_sf0  (
    .a(\s[26].u.m00 ),
    .b(\s[26].u.m02 ),
    .y(\s[26].u.sf0 )
  );
  g_or \s[26].u.u_sf1  (
    .a(\s[26].u.m11 ),
    .b(\s[25].u.y0 ),
    .y(\s[26].u.sf1 )
  );
  g_or \s[26].u.u_st  (
    .a(\s[26].u.st0 ),
    .b(\s[26].u.st1 ),
    .y(\s[26].u.st )
  );
  g_or \s[26].u.u_st0  (
    .a(\s[26].u.m01 ),
    .b(\s[26].u.m10 ),
    .y(\s[26].u.st0 )
  );
  g_or \s[26].u.u_st1  (
    .a(\s[26].u.m12 ),
    .b(\s[25].u.zt ),
    .y(\s[26].u.st1 )
  );
  g_and \s[26].u.u_t0  (
    .a(\s[26].u.tsf ),
    .b(\s[26].u.mcf ),
    .y(\s[26].u.t0 )
  );
  g_or \s[26].u.u_t1  (
    .a(\s[26].u.t1r ),
    .b(\s[26].u.t1b ),
    .y(\s[26].u.t1 )
  );
  g_and \s[26].u.u_t1a  (
    .a(\s[26].u.tst ),
    .b(\s[26].u.mcf ),
    .y(\s[26].u.t1a )
  );
  g_and \s[26].u.u_t1b  (
    .a(\s[26].u.tsf ),
    .b(\s[26].u.mct ),
    .y(\s[26].u.t1b )
  );
  g_or \s[26].u.u_t1r  (
    .a(\s[26].u.t1a ),
    .b(rst),
    .y(\s[26].u.t1r )
  );
  g_and \s[26].u.u_t2  (
    .a(\s[26].u.tst ),
    .b(\s[26].u.mct ),
    .y(\s[26].u.t2 )
  );
  g_nor3 \s[26].u.u_tr  (
    .a(\s[26].u.dnb ),
    .b(\s[26].u.wm ),
    .c(dbl),
    .y(\s[26].u.tr )
  );
  g_and \s[26].u.u_tsf  (
    .a(\s[26].u.msf ),
    .b(\s[26].u.tr ),
    .y(\s[26].u.tsf )
  );
  g_and \s[26].u.u_tst  (
    .a(\s[26].u.mst ),
    .b(\s[26].u.tr ),
    .y(\s[26].u.tst )
  );
  c2 \s[26].u.u_wm  (
    .a(\s[26].u.ks ),
    .b(\s[26].u.kc ),
    .q(\s[26].u.wm )
  );
  g_or \s[26].u.u_wq  (
    .a(\s[26].u.k01 ),
    .b(\s[26].u.k2 ),
    .y(\s[26].u.wq )
  );
  g_and \s[26].u.u_y0  (
    .a(\s[26].u.q0 ),
    .b(dbl),
    .y(\s[26].u.y0 )
  );
  g_and \s[26].u.u_y1  (
    .a(\s[26].u.q1 ),
    .b(dbl),
    .y(\s[26].u.y1 )
  );
  g_and \s[26].u.u_y2  (
    .a(\s[26].u.q2 ),
    .b(dbl),
    .y(\s[26].u.y2 )
  );
  g_or \s[26].u.u_zt  (
    .a(\s[26].u.y1 ),
    .b(\s[26].u.y2 ),
    .y(\s[26].u.zt )
  );
  g_or \s[27].u.u_cf  (
    .a(\s[27].u.cf0 ),
    .b(\s[27].u.cf2 ),
    .y(\s[27].u.cf )
  );
  g_or \s[27].u.u_cf0  (
    .a(\s[27].u.m00 ),
    .b(\s[27].u.m01 ),
    .y(\s[27].u.cf0 )
  );
  g_or \s[27].u.u_cf1  (
    .a(\s[27].u.y0 ),
    .b(\s[27].u.y1 ),
    .y(\s[27].u.cf1 )
  );
  g_or \s[27].u.u_cf2  (
    .a(\s[27].u.m10 ),
    .b(\s[27].u.cf1 ),
    .y(\s[27].u.cf2 )
  );
  g_or \s[27].u.u_ct  (
    .a(\s[27].u.ct0 ),
    .b(\s[27].u.ct1 ),
    .y(\s[27].u.ct )
  );
  g_or \s[27].u.u_ct0  (
    .a(\s[27].u.m02 ),
    .b(\s[27].u.m11 ),
    .y(\s[27].u.ct0 )
  );
  g_or \s[27].u.u_ct1  (
    .a(\s[27].u.m12 ),
    .b(\s[27].u.y2 ),
    .y(\s[27].u.ct1 )
  );
  g_or \s[27].u.u_dn  (
    .a(\s[27].u.done ),
    .b(\s[27].u.wq ),
    .y(\s[27].u.dn )
  );
  g_nor \s[27].u.u_dnb  (
    .a(\s[27].u.wm ),
    .b(\s[27].u.done ),
    .y(\s[27].u.dnb )
  );
  g_nor \s[27].u.u_done  (
    .a(\s[27].u.wq ),
    .b(\s[27].u.dnb ),
    .y(\s[27].u.done )
  );
  g_and \s[27].u.u_k0  (
    .a(\s[27].u.t0 ),
    .b(\s[27].u.q0 ),
    .y(\s[27].u.k0 )
  );
  g_or \s[27].u.u_k01  (
    .a(\s[27].u.k0 ),
    .b(\s[27].u.k1 ),
    .y(\s[27].u.k01 )
  );
  g_and \s[27].u.u_k1  (
    .a(\s[27].u.t1 ),
    .b(\s[27].u.q1 ),
    .y(\s[27].u.k1 )
  );
  g_and \s[27].u.u_k2  (
    .a(\s[27].u.t2 ),
    .b(\s[27].u.q2 ),
    .y(\s[27].u.k2 )
  );
  g_or \s[27].u.u_kc  (
    .a(\s[27].u.kc0 ),
    .b(\s[27].u.kc1 ),
    .y(\s[27].u.kc )
  );
  g_and \s[27].u.u_kc0  (
    .a(\s[26].u.ct ),
    .b(\s[27].u.mct ),
    .y(\s[27].u.kc0 )
  );
  g_and \s[27].u.u_kc1  (
    .a(\s[26].u.cf ),
    .b(\s[27].u.mcf ),
    .y(\s[27].u.kc1 )
  );
  g_or \s[27].u.u_ks  (
    .a(\s[27].u.ks0 ),
    .b(\s[27].u.ks1 ),
    .y(\s[27].u.ks )
  );
  g_and \s[27].u.u_ks0  (
    .a(\s[27].u.st ),
    .b(\s[27].u.mst ),
    .y(\s[27].u.ks0 )
  );
  g_and \s[27].u.u_ks1  (
    .a(\s[27].u.sf ),
    .b(\s[27].u.msf ),
    .y(\s[27].u.ks1 )
  );
  g_and \s[27].u.u_m00  (
    .a(\s[27].u.q0 ),
    .b(x0[27]),
    .y(\s[27].u.m00 )
  );
  g_and \s[27].u.u_m01  (
    .a(\s[27].u.q1 ),
    .b(x0[27]),
    .y(\s[27].u.m01 )
  );
  g_and \s[27].u.u_m02  (
    .a(\s[27].u.q2 ),
    .b(x0[27]),
    .y(\s[27].u.m02 )
  );
  g_and \s[27].u.u_m10  (
    .a(\s[27].u.q0 ),
    .b(x1[27]),
    .y(\s[27].u.m10 )
  );
  g_and \s[27].u.u_m11  (
    .a(\s[27].u.q1 ),
    .b(x1[27]),
    .y(\s[27].u.m11 )
  );
  g_and \s[27].u.u_m12  (
    .a(\s[27].u.q2 ),
    .b(x1[27]),
    .y(\s[27].u.m12 )
  );
  g_nor \s[27].u.u_mcf  (
    .a(\s[26].u.ct ),
    .b(\s[27].u.mct ),
    .y(\s[27].u.mcf )
  );
  g_nor \s[27].u.u_mct  (
    .a(\s[26].u.cf ),
    .b(\s[27].u.mcf ),
    .y(\s[27].u.mct )
  );
  g_nor \s[27].u.u_msf  (
    .a(\s[27].u.st ),
    .b(\s[27].u.mst ),
    .y(\s[27].u.msf )
  );
  g_nor \s[27].u.u_mst  (
    .a(\s[27].u.sf ),
    .b(\s[27].u.msf ),
    .y(\s[27].u.mst )
  );
  g_nor4 \s[27].u.u_q0  (
    .a(\s[27].u.t1 ),
    .b(\s[27].u.t2 ),
    .c(\s[27].u.q1 ),
    .d(\s[27].u.q2 ),
    .y(\s[27].u.q0 )
  );
  g_nor4 \s[27].u.u_q1  (
    .a(\s[27].u.t0 ),
    .b(\s[27].u.t2 ),
    .c(\s[27].u.q0 ),
    .d(\s[27].u.q2 ),
    .y(\s[27].u.q1 )
  );
  g_nor4 \s[27].u.u_q2  (
    .a(\s[27].u.t0 ),
    .b(\s[27].u.t1 ),
    .c(\s[27].u.q0 ),
    .d(\s[27].u.q1 ),
    .y(\s[27].u.q2 )
  );
  g_or \s[27].u.u_sf  (
    .a(\s[27].u.sf0 ),
    .b(\s[27].u.sf1 ),
    .y(\s[27].u.sf )
  );
  g_or \s[27].u.u_sf0  (
    .a(\s[27].u.m00 ),
    .b(\s[27].u.m02 ),
    .y(\s[27].u.sf0 )
  );
  g_or \s[27].u.u_sf1  (
    .a(\s[27].u.m11 ),
    .b(\s[26].u.y0 ),
    .y(\s[27].u.sf1 )
  );
  g_or \s[27].u.u_st  (
    .a(\s[27].u.st0 ),
    .b(\s[27].u.st1 ),
    .y(\s[27].u.st )
  );
  g_or \s[27].u.u_st0  (
    .a(\s[27].u.m01 ),
    .b(\s[27].u.m10 ),
    .y(\s[27].u.st0 )
  );
  g_or \s[27].u.u_st1  (
    .a(\s[27].u.m12 ),
    .b(\s[26].u.zt ),
    .y(\s[27].u.st1 )
  );
  g_and \s[27].u.u_t0  (
    .a(\s[27].u.tsf ),
    .b(\s[27].u.mcf ),
    .y(\s[27].u.t0 )
  );
  g_or \s[27].u.u_t1  (
    .a(\s[27].u.t1r ),
    .b(\s[27].u.t1b ),
    .y(\s[27].u.t1 )
  );
  g_and \s[27].u.u_t1a  (
    .a(\s[27].u.tst ),
    .b(\s[27].u.mcf ),
    .y(\s[27].u.t1a )
  );
  g_and \s[27].u.u_t1b  (
    .a(\s[27].u.tsf ),
    .b(\s[27].u.mct ),
    .y(\s[27].u.t1b )
  );
  g_or \s[27].u.u_t1r  (
    .a(\s[27].u.t1a ),
    .b(rst),
    .y(\s[27].u.t1r )
  );
  g_and \s[27].u.u_t2  (
    .a(\s[27].u.tst ),
    .b(\s[27].u.mct ),
    .y(\s[27].u.t2 )
  );
  g_nor3 \s[27].u.u_tr  (
    .a(\s[27].u.dnb ),
    .b(\s[27].u.wm ),
    .c(dbl),
    .y(\s[27].u.tr )
  );
  g_and \s[27].u.u_tsf  (
    .a(\s[27].u.msf ),
    .b(\s[27].u.tr ),
    .y(\s[27].u.tsf )
  );
  g_and \s[27].u.u_tst  (
    .a(\s[27].u.mst ),
    .b(\s[27].u.tr ),
    .y(\s[27].u.tst )
  );
  c2 \s[27].u.u_wm  (
    .a(\s[27].u.ks ),
    .b(\s[27].u.kc ),
    .q(\s[27].u.wm )
  );
  g_or \s[27].u.u_wq  (
    .a(\s[27].u.k01 ),
    .b(\s[27].u.k2 ),
    .y(\s[27].u.wq )
  );
  g_and \s[27].u.u_y0  (
    .a(\s[27].u.q0 ),
    .b(dbl),
    .y(\s[27].u.y0 )
  );
  g_and \s[27].u.u_y1  (
    .a(\s[27].u.q1 ),
    .b(dbl),
    .y(\s[27].u.y1 )
  );
  g_and \s[27].u.u_y2  (
    .a(\s[27].u.q2 ),
    .b(dbl),
    .y(\s[27].u.y2 )
  );
  g_or \s[27].u.u_zt  (
    .a(\s[27].u.y1 ),
    .b(\s[27].u.y2 ),
    .y(\s[27].u.zt )
  );
  g_or \s[28].u.u_cf  (
    .a(\s[28].u.cf0 ),
    .b(\s[28].u.cf2 ),
    .y(\s[28].u.cf )
  );
  g_or \s[28].u.u_cf0  (
    .a(\s[28].u.m00 ),
    .b(\s[28].u.m01 ),
    .y(\s[28].u.cf0 )
  );
  g_or \s[28].u.u_cf1  (
    .a(\s[28].u.y0 ),
    .b(\s[28].u.y1 ),
    .y(\s[28].u.cf1 )
  );
  g_or \s[28].u.u_cf2  (
    .a(\s[28].u.m10 ),
    .b(\s[28].u.cf1 ),
    .y(\s[28].u.cf2 )
  );
  g_or \s[28].u.u_ct  (
    .a(\s[28].u.ct0 ),
    .b(\s[28].u.ct1 ),
    .y(\s[28].u.ct )
  );
  g_or \s[28].u.u_ct0  (
    .a(\s[28].u.m02 ),
    .b(\s[28].u.m11 ),
    .y(\s[28].u.ct0 )
  );
  g_or \s[28].u.u_ct1  (
    .a(\s[28].u.m12 ),
    .b(\s[28].u.y2 ),
    .y(\s[28].u.ct1 )
  );
  g_or \s[28].u.u_dn  (
    .a(\s[28].u.done ),
    .b(\s[28].u.wq ),
    .y(\s[28].u.dn )
  );
  g_nor \s[28].u.u_dnb  (
    .a(\s[28].u.wm ),
    .b(\s[28].u.done ),
    .y(\s[28].u.dnb )
  );
  g_nor \s[28].u.u_done  (
    .a(\s[28].u.wq ),
    .b(\s[28].u.dnb ),
    .y(\s[28].u.done )
  );
  g_and \s[28].u.u_k0  (
    .a(\s[28].u.t0 ),
    .b(\s[28].u.q0 ),
    .y(\s[28].u.k0 )
  );
  g_or \s[28].u.u_k01  (
    .a(\s[28].u.k0 ),
    .b(\s[28].u.k1 ),
    .y(\s[28].u.k01 )
  );
  g_and \s[28].u.u_k1  (
    .a(\s[28].u.t1 ),
    .b(\s[28].u.q1 ),
    .y(\s[28].u.k1 )
  );
  g_and \s[28].u.u_k2  (
    .a(\s[28].u.t2 ),
    .b(\s[28].u.q2 ),
    .y(\s[28].u.k2 )
  );
  g_or \s[28].u.u_kc  (
    .a(\s[28].u.kc0 ),
    .b(\s[28].u.kc1 ),
    .y(\s[28].u.kc )
  );
  g_and \s[28].u.u_kc0  (
    .a(\s[27].u.ct ),
    .b(\s[28].u.mct ),
    .y(\s[28].u.kc0 )
  );
  g_and \s[28].u.u_kc1  (
    .a(\s[27].u.cf ),
    .b(\s[28].u.mcf ),
    .y(\s[28].u.kc1 )
  );
  g_or \s[28].u.u_ks  (
    .a(\s[28].u.ks0 ),
    .b(\s[28].u.ks1 ),
    .y(\s[28].u.ks )
  );
  g_and \s[28].u.u_ks0  (
    .a(\s[28].u.st ),
    .b(\s[28].u.mst ),
    .y(\s[28].u.ks0 )
  );
  g_and \s[28].u.u_ks1  (
    .a(\s[28].u.sf ),
    .b(\s[28].u.msf ),
    .y(\s[28].u.ks1 )
  );
  g_and \s[28].u.u_m00  (
    .a(\s[28].u.q0 ),
    .b(x0[28]),
    .y(\s[28].u.m00 )
  );
  g_and \s[28].u.u_m01  (
    .a(\s[28].u.q1 ),
    .b(x0[28]),
    .y(\s[28].u.m01 )
  );
  g_and \s[28].u.u_m02  (
    .a(\s[28].u.q2 ),
    .b(x0[28]),
    .y(\s[28].u.m02 )
  );
  g_and \s[28].u.u_m10  (
    .a(\s[28].u.q0 ),
    .b(x1[28]),
    .y(\s[28].u.m10 )
  );
  g_and \s[28].u.u_m11  (
    .a(\s[28].u.q1 ),
    .b(x1[28]),
    .y(\s[28].u.m11 )
  );
  g_and \s[28].u.u_m12  (
    .a(\s[28].u.q2 ),
    .b(x1[28]),
    .y(\s[28].u.m12 )
  );
  g_nor \s[28].u.u_mcf  (
    .a(\s[27].u.ct ),
    .b(\s[28].u.mct ),
    .y(\s[28].u.mcf )
  );
  g_nor \s[28].u.u_mct  (
    .a(\s[27].u.cf ),
    .b(\s[28].u.mcf ),
    .y(\s[28].u.mct )
  );
  g_nor \s[28].u.u_msf  (
    .a(\s[28].u.st ),
    .b(\s[28].u.mst ),
    .y(\s[28].u.msf )
  );
  g_nor \s[28].u.u_mst  (
    .a(\s[28].u.sf ),
    .b(\s[28].u.msf ),
    .y(\s[28].u.mst )
  );
  g_nor4 \s[28].u.u_q0  (
    .a(\s[28].u.t1 ),
    .b(\s[28].u.t2 ),
    .c(\s[28].u.q1 ),
    .d(\s[28].u.q2 ),
    .y(\s[28].u.q0 )
  );
  g_nor4 \s[28].u.u_q1  (
    .a(\s[28].u.t0 ),
    .b(\s[28].u.t2 ),
    .c(\s[28].u.q0 ),
    .d(\s[28].u.q2 ),
    .y(\s[28].u.q1 )
  );
  g_nor4 \s[28].u.u_q2  (
    .a(\s[28].u.t0 ),
    .b(\s[28].u.t1 ),
    .c(\s[28].u.q0 ),
    .d(\s[28].u.q1 ),
    .y(\s[28].u.q2 )
  );
  g_or \s[28].u.u_sf  (
    .a(\s[28].u.sf0 ),
    .b(\s[28].u.sf1 ),
    .y(\s[28].u.sf )
  );
  g_or \s[28].u.u_sf0  (
    .a(\s[28].u.m00 ),
    .b(\s[28].u.m02 ),
    .y(\s[28].u.sf0 )
  );
  g_or \s[28].u.u_sf1  (
    .a(\s[28].u.m11 ),
    .b(\s[27].u.y0 ),
    .y(\s[28].u.sf1 )
  );
  g_or \s[28].u.u_st  (
    .a(\s[28].u.st0 ),
    .b(\s[28].u.st1 ),
    .y(\s[28].u.st )
  );
  g_or \s[28].u.u_st0  (
    .a(\s[28].u.m01 ),
    .b(\s[28].u.m10 ),
    .y(\s[28].u.st0 )
  );
  g_or \s[28].u.u_st1  (
    .a(\s[28].u.m12 ),
    .b(\s[27].u.zt ),
    .y(\s[28].u.st1 )
  );
  g_and \s[28].u.u_t0  (
    .a(\s[28].u.tsf ),
    .b(\s[28].u.mcf ),
    .y(\s[28].u.t0 )
  );
  g_or \s[28].u.u_t1  (
    .a(\s[28].u.t1r ),
    .b(\s[28].u.t1b ),
    .y(\s[28].u.t1 )
  );
  g_and \s[28].u.u_t1a  (
    .a(\s[28].u.tst ),
    .b(\s[28].u.mcf ),
    .y(\s[28].u.t1a )
  );
  g_and \s[28].u.u_t1b  (
    .a(\s[28].u.tsf ),
    .b(\s[28].u.mct ),
    .y(\s[28].u.t1b )
  );
  g_or \s[28].u.u_t1r  (
    .a(\s[28].u.t1a ),
    .b(rst),
    .y(\s[28].u.t1r )
  );
  g_and \s[28].u.u_t2  (
    .a(\s[28].u.tst ),
    .b(\s[28].u.mct ),
    .y(\s[28].u.t2 )
  );
  g_nor3 \s[28].u.u_tr  (
    .a(\s[28].u.dnb ),
    .b(\s[28].u.wm ),
    .c(dbl),
    .y(\s[28].u.tr )
  );
  g_and \s[28].u.u_tsf  (
    .a(\s[28].u.msf ),
    .b(\s[28].u.tr ),
    .y(\s[28].u.tsf )
  );
  g_and \s[28].u.u_tst  (
    .a(\s[28].u.mst ),
    .b(\s[28].u.tr ),
    .y(\s[28].u.tst )
  );
  c2 \s[28].u.u_wm  (
    .a(\s[28].u.ks ),
    .b(\s[28].u.kc ),
    .q(\s[28].u.wm )
  );
  g_or \s[28].u.u_wq  (
    .a(\s[28].u.k01 ),
    .b(\s[28].u.k2 ),
    .y(\s[28].u.wq )
  );
  g_and \s[28].u.u_y0  (
    .a(\s[28].u.q0 ),
    .b(dbl),
    .y(\s[28].u.y0 )
  );
  g_and \s[28].u.u_y1  (
    .a(\s[28].u.q1 ),
    .b(dbl),
    .y(\s[28].u.y1 )
  );
  g_and \s[28].u.u_y2  (
    .a(\s[28].u.q2 ),
    .b(dbl),
    .y(\s[28].u.y2 )
  );
  g_or \s[28].u.u_zt  (
    .a(\s[28].u.y1 ),
    .b(\s[28].u.y2 ),
    .y(\s[28].u.zt )
  );
  g_or \s[29].u.u_cf  (
    .a(\s[29].u.cf0 ),
    .b(\s[29].u.cf2 ),
    .y(\s[29].u.cf )
  );
  g_or \s[29].u.u_cf0  (
    .a(\s[29].u.m00 ),
    .b(\s[29].u.m01 ),
    .y(\s[29].u.cf0 )
  );
  g_or \s[29].u.u_cf1  (
    .a(\s[29].u.y0 ),
    .b(\s[29].u.y1 ),
    .y(\s[29].u.cf1 )
  );
  g_or \s[29].u.u_cf2  (
    .a(\s[29].u.m10 ),
    .b(\s[29].u.cf1 ),
    .y(\s[29].u.cf2 )
  );
  g_or \s[29].u.u_ct  (
    .a(\s[29].u.ct0 ),
    .b(\s[29].u.ct1 ),
    .y(\s[29].u.ct )
  );
  g_or \s[29].u.u_ct0  (
    .a(\s[29].u.m02 ),
    .b(\s[29].u.m11 ),
    .y(\s[29].u.ct0 )
  );
  g_or \s[29].u.u_ct1  (
    .a(\s[29].u.m12 ),
    .b(\s[29].u.y2 ),
    .y(\s[29].u.ct1 )
  );
  g_or \s[29].u.u_dn  (
    .a(\s[29].u.done ),
    .b(\s[29].u.wq ),
    .y(\s[29].u.dn )
  );
  g_nor \s[29].u.u_dnb  (
    .a(\s[29].u.wm ),
    .b(\s[29].u.done ),
    .y(\s[29].u.dnb )
  );
  g_nor \s[29].u.u_done  (
    .a(\s[29].u.wq ),
    .b(\s[29].u.dnb ),
    .y(\s[29].u.done )
  );
  g_and \s[29].u.u_k0  (
    .a(\s[29].u.t0 ),
    .b(\s[29].u.q0 ),
    .y(\s[29].u.k0 )
  );
  g_or \s[29].u.u_k01  (
    .a(\s[29].u.k0 ),
    .b(\s[29].u.k1 ),
    .y(\s[29].u.k01 )
  );
  g_and \s[29].u.u_k1  (
    .a(\s[29].u.t1 ),
    .b(\s[29].u.q1 ),
    .y(\s[29].u.k1 )
  );
  g_and \s[29].u.u_k2  (
    .a(\s[29].u.t2 ),
    .b(\s[29].u.q2 ),
    .y(\s[29].u.k2 )
  );
  g_or \s[29].u.u_kc  (
    .a(\s[29].u.kc0 ),
    .b(\s[29].u.kc1 ),
    .y(\s[29].u.kc )
  );
  g_and \s[29].u.u_kc0  (
    .a(\s[28].u.ct ),
    .b(\s[29].u.mct ),
    .y(\s[29].u.kc0 )
  );
  g_and \s[29].u.u_kc1  (
    .a(\s[28].u.cf ),
    .b(\s[29].u.mcf ),
    .y(\s[29].u.kc1 )
  );
  g_or \s[29].u.u_ks  (
    .a(\s[29].u.ks0 ),
    .b(\s[29].u.ks1 ),
    .y(\s[29].u.ks )
  );
  g_and \s[29].u.u_ks0  (
    .a(\s[29].u.st ),
    .b(\s[29].u.mst ),
    .y(\s[29].u.ks0 )
  );
  g_and \s[29].u.u_ks1  (
    .a(\s[29].u.sf ),
    .b(\s[29].u.msf ),
    .y(\s[29].u.ks1 )
  );
  g_and \s[29].u.u_m00  (
    .a(\s[29].u.q0 ),
    .b(x0[29]),
    .y(\s[29].u.m00 )
  );
  g_and \s[29].u.u_m01  (
    .a(\s[29].u.q1 ),
    .b(x0[29]),
    .y(\s[29].u.m01 )
  );
  g_and \s[29].u.u_m02  (
    .a(\s[29].u.q2 ),
    .b(x0[29]),
    .y(\s[29].u.m02 )
  );
  g_and \s[29].u.u_m10  (
    .a(\s[29].u.q0 ),
    .b(x1[29]),
    .y(\s[29].u.m10 )
  );
  g_and \s[29].u.u_m11  (
    .a(\s[29].u.q1 ),
    .b(x1[29]),
    .y(\s[29].u.m11 )
  );
  g_and \s[29].u.u_m12  (
    .a(\s[29].u.q2 ),
    .b(x1[29]),
    .y(\s[29].u.m12 )
  );
  g_nor \s[29].u.u_mcf  (
    .a(\s[28].u.ct ),
    .b(\s[29].u.mct ),
    .y(\s[29].u.mcf )
  );
  g_nor \s[29].u.u_mct  (
    .a(\s[28].u.cf ),
    .b(\s[29].u.mcf ),
    .y(\s[29].u.mct )
  );
  g_nor \s[29].u.u_msf  (
    .a(\s[29].u.st ),
    .b(\s[29].u.mst ),
    .y(\s[29].u.msf )
  );
  g_nor \s[29].u.u_mst  (
    .a(\s[29].u.sf ),
    .b(\s[29].u.msf ),
    .y(\s[29].u.mst )
  );
  g_nor4 \s[29].u.u_q0  (
    .a(\s[29].u.t1 ),
    .b(\s[29].u.t2 ),
    .c(\s[29].u.q1 ),
    .d(\s[29].u.q2 ),
    .y(\s[29].u.q0 )
  );
  g_nor4 \s[29].u.u_q1  (
    .a(\s[29].u.t0 ),
    .b(\s[29].u.t2 ),
    .c(\s[29].u.q0 ),
    .d(\s[29].u.q2 ),
    .y(\s[29].u.q1 )
  );
  g_nor4 \s[29].u.u_q2  (
    .a(\s[29].u.t0 ),
    .b(\s[29].u.t1 ),
    .c(\s[29].u.q0 ),
    .d(\s[29].u.q1 ),
    .y(\s[29].u.q2 )
  );
  g_or \s[29].u.u_sf  (
    .a(\s[29].u.sf0 ),
    .b(\s[29].u.sf1 ),
    .y(\s[29].u.sf )
  );
  g_or \s[29].u.u_sf0  (
    .a(\s[29].u.m00 ),
    .b(\s[29].u.m02 ),
    .y(\s[29].u.sf0 )
  );
  g_or \s[29].u.u_sf1  (
    .a(\s[29].u.m11 ),
    .b(\s[28].u.y0 ),
    .y(\s[29].u.sf1 )
  );
  g_or \s[29].u.u_st  (
    .a(\s[29].u.st0 ),
    .b(\s[29].u.st1 ),
    .y(\s[29].u.st )
  );
  g_or \s[29].u.u_st0  (
    .a(\s[29].u.m01 ),
    .b(\s[29].u.m10 ),
    .y(\s[29].u.st0 )
  );
  g_or \s[29].u.u_st1  (
    .a(\s[29].u.m12 ),
    .b(\s[28].u.zt ),
    .y(\s[29].u.st1 )
  );
  g_and \s[29].u.u_t0  (
    .a(\s[29].u.tsf ),
    .b(\s[29].u.mcf ),
    .y(\s[29].u.t0 )
  );
  g_or \s[29].u.u_t1  (
    .a(\s[29].u.t1r ),
    .b(\s[29].u.t1b ),
    .y(\s[29].u.t1 )
  );
  g_and \s[29].u.u_t1a  (
    .a(\s[29].u.tst ),
    .b(\s[29].u.mcf ),
    .y(\s[29].u.t1a )
  );
  g_and \s[29].u.u_t1b  (
    .a(\s[29].u.tsf ),
    .b(\s[29].u.mct ),
    .y(\s[29].u.t1b )
  );
  g_or \s[29].u.u_t1r  (
    .a(\s[29].u.t1a ),
    .b(rst),
    .y(\s[29].u.t1r )
  );
  g_and \s[29].u.u_t2  (
    .a(\s[29].u.tst ),
    .b(\s[29].u.mct ),
    .y(\s[29].u.t2 )
  );
  g_nor3 \s[29].u.u_tr  (
    .a(\s[29].u.dnb ),
    .b(\s[29].u.wm ),
    .c(dbl),
    .y(\s[29].u.tr )
  );
  g_and \s[29].u.u_tsf  (
    .a(\s[29].u.msf ),
    .b(\s[29].u.tr ),
    .y(\s[29].u.tsf )
  );
  g_and \s[29].u.u_tst  (
    .a(\s[29].u.mst ),
    .b(\s[29].u.tr ),
    .y(\s[29].u.tst )
  );
  c2 \s[29].u.u_wm  (
    .a(\s[29].u.ks ),
    .b(\s[29].u.kc ),
    .q(\s[29].u.wm )
  );
  g_or \s[29].u.u_wq  (
    .a(\s[29].u.k01 ),
    .b(\s[29].u.k2 ),
    .y(\s[29].u.wq )
  );
  g_and \s[29].u.u_y0  (
    .a(\s[29].u.q0 ),
    .b(dbl),
    .y(\s[29].u.y0 )
  );
  g_and \s[29].u.u_y1  (
    .a(\s[29].u.q1 ),
    .b(dbl),
    .y(\s[29].u.y1 )
  );
  g_and \s[29].u.u_y2  (
    .a(\s[29].u.q2 ),
    .b(dbl),
    .y(\s[29].u.y2 )
  );
  g_or \s[29].u.u_zt  (
    .a(\s[29].u.y1 ),
    .b(\s[29].u.y2 ),
    .y(\s[29].u.zt )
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
  g_or \s[30].u.u_cf  (
    .a(\s[30].u.cf0 ),
    .b(\s[30].u.cf2 ),
    .y(\s[0].u.cif )
  );
  g_or \s[30].u.u_cf0  (
    .a(\s[30].u.m00 ),
    .b(\s[30].u.m01 ),
    .y(\s[30].u.cf0 )
  );
  g_or \s[30].u.u_cf1  (
    .a(\s[0].u.zif ),
    .b(\s[30].u.y1 ),
    .y(\s[30].u.cf1 )
  );
  g_or \s[30].u.u_cf2  (
    .a(\s[30].u.m10 ),
    .b(\s[30].u.cf1 ),
    .y(\s[30].u.cf2 )
  );
  g_or \s[30].u.u_ct  (
    .a(\s[30].u.ct0 ),
    .b(\s[30].u.ct1 ),
    .y(\s[0].u.cit )
  );
  g_or \s[30].u.u_ct0  (
    .a(\s[30].u.m02 ),
    .b(\s[30].u.m11 ),
    .y(\s[30].u.ct0 )
  );
  g_or \s[30].u.u_ct1  (
    .a(\s[30].u.m12 ),
    .b(\s[30].u.y2 ),
    .y(\s[30].u.ct1 )
  );
  g_or \s[30].u.u_dn  (
    .a(\s[30].u.done ),
    .b(\s[30].u.wq ),
    .y(\s[30].u.dn )
  );
  g_nor \s[30].u.u_dnb  (
    .a(\s[30].u.wm ),
    .b(\s[30].u.done ),
    .y(\s[30].u.dnb )
  );
  g_nor \s[30].u.u_done  (
    .a(\s[30].u.wq ),
    .b(\s[30].u.dnb ),
    .y(\s[30].u.done )
  );
  g_and \s[30].u.u_k0  (
    .a(\s[30].u.t0 ),
    .b(\s[30].u.q0 ),
    .y(\s[30].u.k0 )
  );
  g_or \s[30].u.u_k01  (
    .a(\s[30].u.k0 ),
    .b(\s[30].u.k1 ),
    .y(\s[30].u.k01 )
  );
  g_and \s[30].u.u_k1  (
    .a(\s[30].u.t1 ),
    .b(\s[30].u.q1 ),
    .y(\s[30].u.k1 )
  );
  g_and \s[30].u.u_k2  (
    .a(\s[30].u.t2 ),
    .b(\s[30].u.q2 ),
    .y(\s[30].u.k2 )
  );
  g_or \s[30].u.u_kc  (
    .a(\s[30].u.kc0 ),
    .b(\s[30].u.kc1 ),
    .y(\s[30].u.kc )
  );
  g_and \s[30].u.u_kc0  (
    .a(\s[29].u.ct ),
    .b(\s[30].u.mct ),
    .y(\s[30].u.kc0 )
  );
  g_and \s[30].u.u_kc1  (
    .a(\s[29].u.cf ),
    .b(\s[30].u.mcf ),
    .y(\s[30].u.kc1 )
  );
  g_or \s[30].u.u_ks  (
    .a(\s[30].u.ks0 ),
    .b(\s[30].u.ks1 ),
    .y(\s[30].u.ks )
  );
  g_and \s[30].u.u_ks0  (
    .a(\s[30].u.st ),
    .b(\s[30].u.mst ),
    .y(\s[30].u.ks0 )
  );
  g_and \s[30].u.u_ks1  (
    .a(\s[30].u.sf ),
    .b(\s[30].u.msf ),
    .y(\s[30].u.ks1 )
  );
  g_and \s[30].u.u_m00  (
    .a(\s[30].u.q0 ),
    .b(x0[30]),
    .y(\s[30].u.m00 )
  );
  g_and \s[30].u.u_m01  (
    .a(\s[30].u.q1 ),
    .b(x0[30]),
    .y(\s[30].u.m01 )
  );
  g_and \s[30].u.u_m02  (
    .a(\s[30].u.q2 ),
    .b(x0[30]),
    .y(\s[30].u.m02 )
  );
  g_and \s[30].u.u_m10  (
    .a(\s[30].u.q0 ),
    .b(x1[30]),
    .y(\s[30].u.m10 )
  );
  g_and \s[30].u.u_m11  (
    .a(\s[30].u.q1 ),
    .b(x1[30]),
    .y(\s[30].u.m11 )
  );
  g_and \s[30].u.u_m12  (
    .a(\s[30].u.q2 ),
    .b(x1[30]),
    .y(\s[30].u.m12 )
  );
  g_nor \s[30].u.u_mcf  (
    .a(\s[29].u.ct ),
    .b(\s[30].u.mct ),
    .y(\s[30].u.mcf )
  );
  g_nor \s[30].u.u_mct  (
    .a(\s[29].u.cf ),
    .b(\s[30].u.mcf ),
    .y(\s[30].u.mct )
  );
  g_nor \s[30].u.u_msf  (
    .a(\s[30].u.st ),
    .b(\s[30].u.mst ),
    .y(\s[30].u.msf )
  );
  g_nor \s[30].u.u_mst  (
    .a(\s[30].u.sf ),
    .b(\s[30].u.msf ),
    .y(\s[30].u.mst )
  );
  g_nor4 \s[30].u.u_q0  (
    .a(\s[30].u.t1 ),
    .b(\s[30].u.t2 ),
    .c(\s[30].u.q1 ),
    .d(\s[30].u.q2 ),
    .y(\s[30].u.q0 )
  );
  g_nor4 \s[30].u.u_q1  (
    .a(\s[30].u.t0 ),
    .b(\s[30].u.t2 ),
    .c(\s[30].u.q0 ),
    .d(\s[30].u.q2 ),
    .y(\s[30].u.q1 )
  );
  g_nor4 \s[30].u.u_q2  (
    .a(\s[30].u.t0 ),
    .b(\s[30].u.t1 ),
    .c(\s[30].u.q0 ),
    .d(\s[30].u.q1 ),
    .y(\s[30].u.q2 )
  );
  g_or \s[30].u.u_sf  (
    .a(\s[30].u.sf0 ),
    .b(\s[30].u.sf1 ),
    .y(\s[30].u.sf )
  );
  g_or \s[30].u.u_sf0  (
    .a(\s[30].u.m00 ),
    .b(\s[30].u.m02 ),
    .y(\s[30].u.sf0 )
  );
  g_or \s[30].u.u_sf1  (
    .a(\s[30].u.m11 ),
    .b(\s[29].u.y0 ),
    .y(\s[30].u.sf1 )
  );
  g_or \s[30].u.u_st  (
    .a(\s[30].u.st0 ),
    .b(\s[30].u.st1 ),
    .y(\s[30].u.st )
  );
  g_or \s[30].u.u_st0  (
    .a(\s[30].u.m01 ),
    .b(\s[30].u.m10 ),
    .y(\s[30].u.st0 )
  );
  g_or \s[30].u.u_st1  (
    .a(\s[30].u.m12 ),
    .b(\s[29].u.zt ),
    .y(\s[30].u.st1 )
  );
  g_and \s[30].u.u_t0  (
    .a(\s[30].u.tsf ),
    .b(\s[30].u.mcf ),
    .y(\s[30].u.t0 )
  );
  g_or \s[30].u.u_t1  (
    .a(\s[30].u.t1r ),
    .b(\s[30].u.t1b ),
    .y(\s[30].u.t1 )
  );
  g_and \s[30].u.u_t1a  (
    .a(\s[30].u.tst ),
    .b(\s[30].u.mcf ),
    .y(\s[30].u.t1a )
  );
  g_and \s[30].u.u_t1b  (
    .a(\s[30].u.tsf ),
    .b(\s[30].u.mct ),
    .y(\s[30].u.t1b )
  );
  g_or \s[30].u.u_t1r  (
    .a(\s[30].u.t1a ),
    .b(rst),
    .y(\s[30].u.t1r )
  );
  g_and \s[30].u.u_t2  (
    .a(\s[30].u.tst ),
    .b(\s[30].u.mct ),
    .y(\s[30].u.t2 )
  );
  g_nor3 \s[30].u.u_tr  (
    .a(\s[30].u.dnb ),
    .b(\s[30].u.wm ),
    .c(dbl),
    .y(\s[30].u.tr )
  );
  g_and \s[30].u.u_tsf  (
    .a(\s[30].u.msf ),
    .b(\s[30].u.tr ),
    .y(\s[30].u.tsf )
  );
  g_and \s[30].u.u_tst  (
    .a(\s[30].u.mst ),
    .b(\s[30].u.tr ),
    .y(\s[30].u.tst )
  );
  c2 \s[30].u.u_wm  (
    .a(\s[30].u.ks ),
    .b(\s[30].u.kc ),
    .q(\s[30].u.wm )
  );
  g_or \s[30].u.u_wq  (
    .a(\s[30].u.k01 ),
    .b(\s[30].u.k2 ),
    .y(\s[30].u.wq )
  );
  g_and \s[30].u.u_y0  (
    .a(\s[30].u.q0 ),
    .b(dbl),
    .y(\s[0].u.zif )
  );
  g_and \s[30].u.u_y1  (
    .a(\s[30].u.q1 ),
    .b(dbl),
    .y(\s[30].u.y1 )
  );
  g_and \s[30].u.u_y2  (
    .a(\s[30].u.q2 ),
    .b(dbl),
    .y(\s[30].u.y2 )
  );
  g_or \s[30].u.u_zt  (
    .a(\s[30].u.y1 ),
    .b(\s[30].u.y2 ),
    .y(\s[0].u.zit )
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
    .y(\s[4].u.cf )
  );
  g_or \s[4].u.u_cf0  (
    .a(\s[4].u.m00 ),
    .b(\s[4].u.m01 ),
    .y(\s[4].u.cf0 )
  );
  g_or \s[4].u.u_cf1  (
    .a(\s[4].u.y0 ),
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
    .y(\s[4].u.ct )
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
    .y(\s[4].u.y0 )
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
    .y(\s[4].u.zt )
  );
  g_or \s[5].u.u_cf  (
    .a(\s[5].u.cf0 ),
    .b(\s[5].u.cf2 ),
    .y(\s[5].u.cf )
  );
  g_or \s[5].u.u_cf0  (
    .a(\s[5].u.m00 ),
    .b(\s[5].u.m01 ),
    .y(\s[5].u.cf0 )
  );
  g_or \s[5].u.u_cf1  (
    .a(\s[5].u.y0 ),
    .b(\s[5].u.y1 ),
    .y(\s[5].u.cf1 )
  );
  g_or \s[5].u.u_cf2  (
    .a(\s[5].u.m10 ),
    .b(\s[5].u.cf1 ),
    .y(\s[5].u.cf2 )
  );
  g_or \s[5].u.u_ct  (
    .a(\s[5].u.ct0 ),
    .b(\s[5].u.ct1 ),
    .y(\s[5].u.ct )
  );
  g_or \s[5].u.u_ct0  (
    .a(\s[5].u.m02 ),
    .b(\s[5].u.m11 ),
    .y(\s[5].u.ct0 )
  );
  g_or \s[5].u.u_ct1  (
    .a(\s[5].u.m12 ),
    .b(\s[5].u.y2 ),
    .y(\s[5].u.ct1 )
  );
  g_or \s[5].u.u_dn  (
    .a(\s[5].u.done ),
    .b(\s[5].u.wq ),
    .y(\s[5].u.dn )
  );
  g_nor \s[5].u.u_dnb  (
    .a(\s[5].u.wm ),
    .b(\s[5].u.done ),
    .y(\s[5].u.dnb )
  );
  g_nor \s[5].u.u_done  (
    .a(\s[5].u.wq ),
    .b(\s[5].u.dnb ),
    .y(\s[5].u.done )
  );
  g_and \s[5].u.u_k0  (
    .a(\s[5].u.t0 ),
    .b(\s[5].u.q0 ),
    .y(\s[5].u.k0 )
  );
  g_or \s[5].u.u_k01  (
    .a(\s[5].u.k0 ),
    .b(\s[5].u.k1 ),
    .y(\s[5].u.k01 )
  );
  g_and \s[5].u.u_k1  (
    .a(\s[5].u.t1 ),
    .b(\s[5].u.q1 ),
    .y(\s[5].u.k1 )
  );
  g_and \s[5].u.u_k2  (
    .a(\s[5].u.t2 ),
    .b(\s[5].u.q2 ),
    .y(\s[5].u.k2 )
  );
  g_or \s[5].u.u_kc  (
    .a(\s[5].u.kc0 ),
    .b(\s[5].u.kc1 ),
    .y(\s[5].u.kc )
  );
  g_and \s[5].u.u_kc0  (
    .a(\s[4].u.ct ),
    .b(\s[5].u.mct ),
    .y(\s[5].u.kc0 )
  );
  g_and \s[5].u.u_kc1  (
    .a(\s[4].u.cf ),
    .b(\s[5].u.mcf ),
    .y(\s[5].u.kc1 )
  );
  g_or \s[5].u.u_ks  (
    .a(\s[5].u.ks0 ),
    .b(\s[5].u.ks1 ),
    .y(\s[5].u.ks )
  );
  g_and \s[5].u.u_ks0  (
    .a(\s[5].u.st ),
    .b(\s[5].u.mst ),
    .y(\s[5].u.ks0 )
  );
  g_and \s[5].u.u_ks1  (
    .a(\s[5].u.sf ),
    .b(\s[5].u.msf ),
    .y(\s[5].u.ks1 )
  );
  g_and \s[5].u.u_m00  (
    .a(\s[5].u.q0 ),
    .b(x0[5]),
    .y(\s[5].u.m00 )
  );
  g_and \s[5].u.u_m01  (
    .a(\s[5].u.q1 ),
    .b(x0[5]),
    .y(\s[5].u.m01 )
  );
  g_and \s[5].u.u_m02  (
    .a(\s[5].u.q2 ),
    .b(x0[5]),
    .y(\s[5].u.m02 )
  );
  g_and \s[5].u.u_m10  (
    .a(\s[5].u.q0 ),
    .b(x1[5]),
    .y(\s[5].u.m10 )
  );
  g_and \s[5].u.u_m11  (
    .a(\s[5].u.q1 ),
    .b(x1[5]),
    .y(\s[5].u.m11 )
  );
  g_and \s[5].u.u_m12  (
    .a(\s[5].u.q2 ),
    .b(x1[5]),
    .y(\s[5].u.m12 )
  );
  g_nor \s[5].u.u_mcf  (
    .a(\s[4].u.ct ),
    .b(\s[5].u.mct ),
    .y(\s[5].u.mcf )
  );
  g_nor \s[5].u.u_mct  (
    .a(\s[4].u.cf ),
    .b(\s[5].u.mcf ),
    .y(\s[5].u.mct )
  );
  g_nor \s[5].u.u_msf  (
    .a(\s[5].u.st ),
    .b(\s[5].u.mst ),
    .y(\s[5].u.msf )
  );
  g_nor \s[5].u.u_mst  (
    .a(\s[5].u.sf ),
    .b(\s[5].u.msf ),
    .y(\s[5].u.mst )
  );
  g_nor4 \s[5].u.u_q0  (
    .a(\s[5].u.t1 ),
    .b(\s[5].u.t2 ),
    .c(\s[5].u.q1 ),
    .d(\s[5].u.q2 ),
    .y(\s[5].u.q0 )
  );
  g_nor4 \s[5].u.u_q1  (
    .a(\s[5].u.t0 ),
    .b(\s[5].u.t2 ),
    .c(\s[5].u.q0 ),
    .d(\s[5].u.q2 ),
    .y(\s[5].u.q1 )
  );
  g_nor4 \s[5].u.u_q2  (
    .a(\s[5].u.t0 ),
    .b(\s[5].u.t1 ),
    .c(\s[5].u.q0 ),
    .d(\s[5].u.q1 ),
    .y(\s[5].u.q2 )
  );
  g_or \s[5].u.u_sf  (
    .a(\s[5].u.sf0 ),
    .b(\s[5].u.sf1 ),
    .y(\s[5].u.sf )
  );
  g_or \s[5].u.u_sf0  (
    .a(\s[5].u.m00 ),
    .b(\s[5].u.m02 ),
    .y(\s[5].u.sf0 )
  );
  g_or \s[5].u.u_sf1  (
    .a(\s[5].u.m11 ),
    .b(\s[4].u.y0 ),
    .y(\s[5].u.sf1 )
  );
  g_or \s[5].u.u_st  (
    .a(\s[5].u.st0 ),
    .b(\s[5].u.st1 ),
    .y(\s[5].u.st )
  );
  g_or \s[5].u.u_st0  (
    .a(\s[5].u.m01 ),
    .b(\s[5].u.m10 ),
    .y(\s[5].u.st0 )
  );
  g_or \s[5].u.u_st1  (
    .a(\s[5].u.m12 ),
    .b(\s[4].u.zt ),
    .y(\s[5].u.st1 )
  );
  g_and \s[5].u.u_t0  (
    .a(\s[5].u.tsf ),
    .b(\s[5].u.mcf ),
    .y(\s[5].u.t0 )
  );
  g_or \s[5].u.u_t1  (
    .a(\s[5].u.t1r ),
    .b(\s[5].u.t1b ),
    .y(\s[5].u.t1 )
  );
  g_and \s[5].u.u_t1a  (
    .a(\s[5].u.tst ),
    .b(\s[5].u.mcf ),
    .y(\s[5].u.t1a )
  );
  g_and \s[5].u.u_t1b  (
    .a(\s[5].u.tsf ),
    .b(\s[5].u.mct ),
    .y(\s[5].u.t1b )
  );
  g_or \s[5].u.u_t1r  (
    .a(\s[5].u.t1a ),
    .b(rst),
    .y(\s[5].u.t1r )
  );
  g_and \s[5].u.u_t2  (
    .a(\s[5].u.tst ),
    .b(\s[5].u.mct ),
    .y(\s[5].u.t2 )
  );
  g_nor3 \s[5].u.u_tr  (
    .a(\s[5].u.dnb ),
    .b(\s[5].u.wm ),
    .c(dbl),
    .y(\s[5].u.tr )
  );
  g_and \s[5].u.u_tsf  (
    .a(\s[5].u.msf ),
    .b(\s[5].u.tr ),
    .y(\s[5].u.tsf )
  );
  g_and \s[5].u.u_tst  (
    .a(\s[5].u.mst ),
    .b(\s[5].u.tr ),
    .y(\s[5].u.tst )
  );
  c2 \s[5].u.u_wm  (
    .a(\s[5].u.ks ),
    .b(\s[5].u.kc ),
    .q(\s[5].u.wm )
  );
  g_or \s[5].u.u_wq  (
    .a(\s[5].u.k01 ),
    .b(\s[5].u.k2 ),
    .y(\s[5].u.wq )
  );
  g_and \s[5].u.u_y0  (
    .a(\s[5].u.q0 ),
    .b(dbl),
    .y(\s[5].u.y0 )
  );
  g_and \s[5].u.u_y1  (
    .a(\s[5].u.q1 ),
    .b(dbl),
    .y(\s[5].u.y1 )
  );
  g_and \s[5].u.u_y2  (
    .a(\s[5].u.q2 ),
    .b(dbl),
    .y(\s[5].u.y2 )
  );
  g_or \s[5].u.u_zt  (
    .a(\s[5].u.y1 ),
    .b(\s[5].u.y2 ),
    .y(\s[5].u.zt )
  );
  g_or \s[6].u.u_cf  (
    .a(\s[6].u.cf0 ),
    .b(\s[6].u.cf2 ),
    .y(\s[6].u.cf )
  );
  g_or \s[6].u.u_cf0  (
    .a(\s[6].u.m00 ),
    .b(\s[6].u.m01 ),
    .y(\s[6].u.cf0 )
  );
  g_or \s[6].u.u_cf1  (
    .a(\s[6].u.y0 ),
    .b(\s[6].u.y1 ),
    .y(\s[6].u.cf1 )
  );
  g_or \s[6].u.u_cf2  (
    .a(\s[6].u.m10 ),
    .b(\s[6].u.cf1 ),
    .y(\s[6].u.cf2 )
  );
  g_or \s[6].u.u_ct  (
    .a(\s[6].u.ct0 ),
    .b(\s[6].u.ct1 ),
    .y(\s[6].u.ct )
  );
  g_or \s[6].u.u_ct0  (
    .a(\s[6].u.m02 ),
    .b(\s[6].u.m11 ),
    .y(\s[6].u.ct0 )
  );
  g_or \s[6].u.u_ct1  (
    .a(\s[6].u.m12 ),
    .b(\s[6].u.y2 ),
    .y(\s[6].u.ct1 )
  );
  g_or \s[6].u.u_dn  (
    .a(\s[6].u.done ),
    .b(\s[6].u.wq ),
    .y(\s[6].u.dn )
  );
  g_nor \s[6].u.u_dnb  (
    .a(\s[6].u.wm ),
    .b(\s[6].u.done ),
    .y(\s[6].u.dnb )
  );
  g_nor \s[6].u.u_done  (
    .a(\s[6].u.wq ),
    .b(\s[6].u.dnb ),
    .y(\s[6].u.done )
  );
  g_and \s[6].u.u_k0  (
    .a(\s[6].u.t0 ),
    .b(\s[6].u.q0 ),
    .y(\s[6].u.k0 )
  );
  g_or \s[6].u.u_k01  (
    .a(\s[6].u.k0 ),
    .b(\s[6].u.k1 ),
    .y(\s[6].u.k01 )
  );
  g_and \s[6].u.u_k1  (
    .a(\s[6].u.t1 ),
    .b(\s[6].u.q1 ),
    .y(\s[6].u.k1 )
  );
  g_and \s[6].u.u_k2  (
    .a(\s[6].u.t2 ),
    .b(\s[6].u.q2 ),
    .y(\s[6].u.k2 )
  );
  g_or \s[6].u.u_kc  (
    .a(\s[6].u.kc0 ),
    .b(\s[6].u.kc1 ),
    .y(\s[6].u.kc )
  );
  g_and \s[6].u.u_kc0  (
    .a(\s[5].u.ct ),
    .b(\s[6].u.mct ),
    .y(\s[6].u.kc0 )
  );
  g_and \s[6].u.u_kc1  (
    .a(\s[5].u.cf ),
    .b(\s[6].u.mcf ),
    .y(\s[6].u.kc1 )
  );
  g_or \s[6].u.u_ks  (
    .a(\s[6].u.ks0 ),
    .b(\s[6].u.ks1 ),
    .y(\s[6].u.ks )
  );
  g_and \s[6].u.u_ks0  (
    .a(\s[6].u.st ),
    .b(\s[6].u.mst ),
    .y(\s[6].u.ks0 )
  );
  g_and \s[6].u.u_ks1  (
    .a(\s[6].u.sf ),
    .b(\s[6].u.msf ),
    .y(\s[6].u.ks1 )
  );
  g_and \s[6].u.u_m00  (
    .a(\s[6].u.q0 ),
    .b(x0[6]),
    .y(\s[6].u.m00 )
  );
  g_and \s[6].u.u_m01  (
    .a(\s[6].u.q1 ),
    .b(x0[6]),
    .y(\s[6].u.m01 )
  );
  g_and \s[6].u.u_m02  (
    .a(\s[6].u.q2 ),
    .b(x0[6]),
    .y(\s[6].u.m02 )
  );
  g_and \s[6].u.u_m10  (
    .a(\s[6].u.q0 ),
    .b(x1[6]),
    .y(\s[6].u.m10 )
  );
  g_and \s[6].u.u_m11  (
    .a(\s[6].u.q1 ),
    .b(x1[6]),
    .y(\s[6].u.m11 )
  );
  g_and \s[6].u.u_m12  (
    .a(\s[6].u.q2 ),
    .b(x1[6]),
    .y(\s[6].u.m12 )
  );
  g_nor \s[6].u.u_mcf  (
    .a(\s[5].u.ct ),
    .b(\s[6].u.mct ),
    .y(\s[6].u.mcf )
  );
  g_nor \s[6].u.u_mct  (
    .a(\s[5].u.cf ),
    .b(\s[6].u.mcf ),
    .y(\s[6].u.mct )
  );
  g_nor \s[6].u.u_msf  (
    .a(\s[6].u.st ),
    .b(\s[6].u.mst ),
    .y(\s[6].u.msf )
  );
  g_nor \s[6].u.u_mst  (
    .a(\s[6].u.sf ),
    .b(\s[6].u.msf ),
    .y(\s[6].u.mst )
  );
  g_nor4 \s[6].u.u_q0  (
    .a(\s[6].u.t1 ),
    .b(\s[6].u.t2 ),
    .c(\s[6].u.q1 ),
    .d(\s[6].u.q2 ),
    .y(\s[6].u.q0 )
  );
  g_nor4 \s[6].u.u_q1  (
    .a(\s[6].u.t0 ),
    .b(\s[6].u.t2 ),
    .c(\s[6].u.q0 ),
    .d(\s[6].u.q2 ),
    .y(\s[6].u.q1 )
  );
  g_nor4 \s[6].u.u_q2  (
    .a(\s[6].u.t0 ),
    .b(\s[6].u.t1 ),
    .c(\s[6].u.q0 ),
    .d(\s[6].u.q1 ),
    .y(\s[6].u.q2 )
  );
  g_or \s[6].u.u_sf  (
    .a(\s[6].u.sf0 ),
    .b(\s[6].u.sf1 ),
    .y(\s[6].u.sf )
  );
  g_or \s[6].u.u_sf0  (
    .a(\s[6].u.m00 ),
    .b(\s[6].u.m02 ),
    .y(\s[6].u.sf0 )
  );
  g_or \s[6].u.u_sf1  (
    .a(\s[6].u.m11 ),
    .b(\s[5].u.y0 ),
    .y(\s[6].u.sf1 )
  );
  g_or \s[6].u.u_st  (
    .a(\s[6].u.st0 ),
    .b(\s[6].u.st1 ),
    .y(\s[6].u.st )
  );
  g_or \s[6].u.u_st0  (
    .a(\s[6].u.m01 ),
    .b(\s[6].u.m10 ),
    .y(\s[6].u.st0 )
  );
  g_or \s[6].u.u_st1  (
    .a(\s[6].u.m12 ),
    .b(\s[5].u.zt ),
    .y(\s[6].u.st1 )
  );
  g_and \s[6].u.u_t0  (
    .a(\s[6].u.tsf ),
    .b(\s[6].u.mcf ),
    .y(\s[6].u.t0 )
  );
  g_or \s[6].u.u_t1  (
    .a(\s[6].u.t1r ),
    .b(\s[6].u.t1b ),
    .y(\s[6].u.t1 )
  );
  g_and \s[6].u.u_t1a  (
    .a(\s[6].u.tst ),
    .b(\s[6].u.mcf ),
    .y(\s[6].u.t1a )
  );
  g_and \s[6].u.u_t1b  (
    .a(\s[6].u.tsf ),
    .b(\s[6].u.mct ),
    .y(\s[6].u.t1b )
  );
  g_or \s[6].u.u_t1r  (
    .a(\s[6].u.t1a ),
    .b(rst),
    .y(\s[6].u.t1r )
  );
  g_and \s[6].u.u_t2  (
    .a(\s[6].u.tst ),
    .b(\s[6].u.mct ),
    .y(\s[6].u.t2 )
  );
  g_nor3 \s[6].u.u_tr  (
    .a(\s[6].u.dnb ),
    .b(\s[6].u.wm ),
    .c(dbl),
    .y(\s[6].u.tr )
  );
  g_and \s[6].u.u_tsf  (
    .a(\s[6].u.msf ),
    .b(\s[6].u.tr ),
    .y(\s[6].u.tsf )
  );
  g_and \s[6].u.u_tst  (
    .a(\s[6].u.mst ),
    .b(\s[6].u.tr ),
    .y(\s[6].u.tst )
  );
  c2 \s[6].u.u_wm  (
    .a(\s[6].u.ks ),
    .b(\s[6].u.kc ),
    .q(\s[6].u.wm )
  );
  g_or \s[6].u.u_wq  (
    .a(\s[6].u.k01 ),
    .b(\s[6].u.k2 ),
    .y(\s[6].u.wq )
  );
  g_and \s[6].u.u_y0  (
    .a(\s[6].u.q0 ),
    .b(dbl),
    .y(\s[6].u.y0 )
  );
  g_and \s[6].u.u_y1  (
    .a(\s[6].u.q1 ),
    .b(dbl),
    .y(\s[6].u.y1 )
  );
  g_and \s[6].u.u_y2  (
    .a(\s[6].u.q2 ),
    .b(dbl),
    .y(\s[6].u.y2 )
  );
  g_or \s[6].u.u_zt  (
    .a(\s[6].u.y1 ),
    .b(\s[6].u.y2 ),
    .y(\s[6].u.zt )
  );
  g_or \s[7].u.u_cf  (
    .a(\s[7].u.cf0 ),
    .b(\s[7].u.cf2 ),
    .y(\s[7].u.cf )
  );
  g_or \s[7].u.u_cf0  (
    .a(\s[7].u.m00 ),
    .b(\s[7].u.m01 ),
    .y(\s[7].u.cf0 )
  );
  g_or \s[7].u.u_cf1  (
    .a(\s[7].u.y0 ),
    .b(\s[7].u.y1 ),
    .y(\s[7].u.cf1 )
  );
  g_or \s[7].u.u_cf2  (
    .a(\s[7].u.m10 ),
    .b(\s[7].u.cf1 ),
    .y(\s[7].u.cf2 )
  );
  g_or \s[7].u.u_ct  (
    .a(\s[7].u.ct0 ),
    .b(\s[7].u.ct1 ),
    .y(\s[7].u.ct )
  );
  g_or \s[7].u.u_ct0  (
    .a(\s[7].u.m02 ),
    .b(\s[7].u.m11 ),
    .y(\s[7].u.ct0 )
  );
  g_or \s[7].u.u_ct1  (
    .a(\s[7].u.m12 ),
    .b(\s[7].u.y2 ),
    .y(\s[7].u.ct1 )
  );
  g_or \s[7].u.u_dn  (
    .a(\s[7].u.done ),
    .b(\s[7].u.wq ),
    .y(\s[7].u.dn )
  );
  g_nor \s[7].u.u_dnb  (
    .a(\s[7].u.wm ),
    .b(\s[7].u.done ),
    .y(\s[7].u.dnb )
  );
  g_nor \s[7].u.u_done  (
    .a(\s[7].u.wq ),
    .b(\s[7].u.dnb ),
    .y(\s[7].u.done )
  );
  g_and \s[7].u.u_k0  (
    .a(\s[7].u.t0 ),
    .b(\s[7].u.q0 ),
    .y(\s[7].u.k0 )
  );
  g_or \s[7].u.u_k01  (
    .a(\s[7].u.k0 ),
    .b(\s[7].u.k1 ),
    .y(\s[7].u.k01 )
  );
  g_and \s[7].u.u_k1  (
    .a(\s[7].u.t1 ),
    .b(\s[7].u.q1 ),
    .y(\s[7].u.k1 )
  );
  g_and \s[7].u.u_k2  (
    .a(\s[7].u.t2 ),
    .b(\s[7].u.q2 ),
    .y(\s[7].u.k2 )
  );
  g_or \s[7].u.u_kc  (
    .a(\s[7].u.kc0 ),
    .b(\s[7].u.kc1 ),
    .y(\s[7].u.kc )
  );
  g_and \s[7].u.u_kc0  (
    .a(\s[6].u.ct ),
    .b(\s[7].u.mct ),
    .y(\s[7].u.kc0 )
  );
  g_and \s[7].u.u_kc1  (
    .a(\s[6].u.cf ),
    .b(\s[7].u.mcf ),
    .y(\s[7].u.kc1 )
  );
  g_or \s[7].u.u_ks  (
    .a(\s[7].u.ks0 ),
    .b(\s[7].u.ks1 ),
    .y(\s[7].u.ks )
  );
  g_and \s[7].u.u_ks0  (
    .a(\s[7].u.st ),
    .b(\s[7].u.mst ),
    .y(\s[7].u.ks0 )
  );
  g_and \s[7].u.u_ks1  (
    .a(\s[7].u.sf ),
    .b(\s[7].u.msf ),
    .y(\s[7].u.ks1 )
  );
  g_and \s[7].u.u_m00  (
    .a(\s[7].u.q0 ),
    .b(x0[7]),
    .y(\s[7].u.m00 )
  );
  g_and \s[7].u.u_m01  (
    .a(\s[7].u.q1 ),
    .b(x0[7]),
    .y(\s[7].u.m01 )
  );
  g_and \s[7].u.u_m02  (
    .a(\s[7].u.q2 ),
    .b(x0[7]),
    .y(\s[7].u.m02 )
  );
  g_and \s[7].u.u_m10  (
    .a(\s[7].u.q0 ),
    .b(x1[7]),
    .y(\s[7].u.m10 )
  );
  g_and \s[7].u.u_m11  (
    .a(\s[7].u.q1 ),
    .b(x1[7]),
    .y(\s[7].u.m11 )
  );
  g_and \s[7].u.u_m12  (
    .a(\s[7].u.q2 ),
    .b(x1[7]),
    .y(\s[7].u.m12 )
  );
  g_nor \s[7].u.u_mcf  (
    .a(\s[6].u.ct ),
    .b(\s[7].u.mct ),
    .y(\s[7].u.mcf )
  );
  g_nor \s[7].u.u_mct  (
    .a(\s[6].u.cf ),
    .b(\s[7].u.mcf ),
    .y(\s[7].u.mct )
  );
  g_nor \s[7].u.u_msf  (
    .a(\s[7].u.st ),
    .b(\s[7].u.mst ),
    .y(\s[7].u.msf )
  );
  g_nor \s[7].u.u_mst  (
    .a(\s[7].u.sf ),
    .b(\s[7].u.msf ),
    .y(\s[7].u.mst )
  );
  g_nor4 \s[7].u.u_q0  (
    .a(\s[7].u.t1 ),
    .b(\s[7].u.t2 ),
    .c(\s[7].u.q1 ),
    .d(\s[7].u.q2 ),
    .y(\s[7].u.q0 )
  );
  g_nor4 \s[7].u.u_q1  (
    .a(\s[7].u.t0 ),
    .b(\s[7].u.t2 ),
    .c(\s[7].u.q0 ),
    .d(\s[7].u.q2 ),
    .y(\s[7].u.q1 )
  );
  g_nor4 \s[7].u.u_q2  (
    .a(\s[7].u.t0 ),
    .b(\s[7].u.t1 ),
    .c(\s[7].u.q0 ),
    .d(\s[7].u.q1 ),
    .y(\s[7].u.q2 )
  );
  g_or \s[7].u.u_sf  (
    .a(\s[7].u.sf0 ),
    .b(\s[7].u.sf1 ),
    .y(\s[7].u.sf )
  );
  g_or \s[7].u.u_sf0  (
    .a(\s[7].u.m00 ),
    .b(\s[7].u.m02 ),
    .y(\s[7].u.sf0 )
  );
  g_or \s[7].u.u_sf1  (
    .a(\s[7].u.m11 ),
    .b(\s[6].u.y0 ),
    .y(\s[7].u.sf1 )
  );
  g_or \s[7].u.u_st  (
    .a(\s[7].u.st0 ),
    .b(\s[7].u.st1 ),
    .y(\s[7].u.st )
  );
  g_or \s[7].u.u_st0  (
    .a(\s[7].u.m01 ),
    .b(\s[7].u.m10 ),
    .y(\s[7].u.st0 )
  );
  g_or \s[7].u.u_st1  (
    .a(\s[7].u.m12 ),
    .b(\s[6].u.zt ),
    .y(\s[7].u.st1 )
  );
  g_and \s[7].u.u_t0  (
    .a(\s[7].u.tsf ),
    .b(\s[7].u.mcf ),
    .y(\s[7].u.t0 )
  );
  g_or \s[7].u.u_t1  (
    .a(\s[7].u.t1r ),
    .b(\s[7].u.t1b ),
    .y(\s[7].u.t1 )
  );
  g_and \s[7].u.u_t1a  (
    .a(\s[7].u.tst ),
    .b(\s[7].u.mcf ),
    .y(\s[7].u.t1a )
  );
  g_and \s[7].u.u_t1b  (
    .a(\s[7].u.tsf ),
    .b(\s[7].u.mct ),
    .y(\s[7].u.t1b )
  );
  g_or \s[7].u.u_t1r  (
    .a(\s[7].u.t1a ),
    .b(rst),
    .y(\s[7].u.t1r )
  );
  g_and \s[7].u.u_t2  (
    .a(\s[7].u.tst ),
    .b(\s[7].u.mct ),
    .y(\s[7].u.t2 )
  );
  g_nor3 \s[7].u.u_tr  (
    .a(\s[7].u.dnb ),
    .b(\s[7].u.wm ),
    .c(dbl),
    .y(\s[7].u.tr )
  );
  g_and \s[7].u.u_tsf  (
    .a(\s[7].u.msf ),
    .b(\s[7].u.tr ),
    .y(\s[7].u.tsf )
  );
  g_and \s[7].u.u_tst  (
    .a(\s[7].u.mst ),
    .b(\s[7].u.tr ),
    .y(\s[7].u.tst )
  );
  c2 \s[7].u.u_wm  (
    .a(\s[7].u.ks ),
    .b(\s[7].u.kc ),
    .q(\s[7].u.wm )
  );
  g_or \s[7].u.u_wq  (
    .a(\s[7].u.k01 ),
    .b(\s[7].u.k2 ),
    .y(\s[7].u.wq )
  );
  g_and \s[7].u.u_y0  (
    .a(\s[7].u.q0 ),
    .b(dbl),
    .y(\s[7].u.y0 )
  );
  g_and \s[7].u.u_y1  (
    .a(\s[7].u.q1 ),
    .b(dbl),
    .y(\s[7].u.y1 )
  );
  g_and \s[7].u.u_y2  (
    .a(\s[7].u.q2 ),
    .b(dbl),
    .y(\s[7].u.y2 )
  );
  g_or \s[7].u.u_zt  (
    .a(\s[7].u.y1 ),
    .b(\s[7].u.y2 ),
    .y(\s[7].u.zt )
  );
  g_or \s[8].u.u_cf  (
    .a(\s[8].u.cf0 ),
    .b(\s[8].u.cf2 ),
    .y(\s[8].u.cf )
  );
  g_or \s[8].u.u_cf0  (
    .a(\s[8].u.m00 ),
    .b(\s[8].u.m01 ),
    .y(\s[8].u.cf0 )
  );
  g_or \s[8].u.u_cf1  (
    .a(\s[8].u.y0 ),
    .b(\s[8].u.y1 ),
    .y(\s[8].u.cf1 )
  );
  g_or \s[8].u.u_cf2  (
    .a(\s[8].u.m10 ),
    .b(\s[8].u.cf1 ),
    .y(\s[8].u.cf2 )
  );
  g_or \s[8].u.u_ct  (
    .a(\s[8].u.ct0 ),
    .b(\s[8].u.ct1 ),
    .y(\s[8].u.ct )
  );
  g_or \s[8].u.u_ct0  (
    .a(\s[8].u.m02 ),
    .b(\s[8].u.m11 ),
    .y(\s[8].u.ct0 )
  );
  g_or \s[8].u.u_ct1  (
    .a(\s[8].u.m12 ),
    .b(\s[8].u.y2 ),
    .y(\s[8].u.ct1 )
  );
  g_or \s[8].u.u_dn  (
    .a(\s[8].u.done ),
    .b(\s[8].u.wq ),
    .y(\s[8].u.dn )
  );
  g_nor \s[8].u.u_dnb  (
    .a(\s[8].u.wm ),
    .b(\s[8].u.done ),
    .y(\s[8].u.dnb )
  );
  g_nor \s[8].u.u_done  (
    .a(\s[8].u.wq ),
    .b(\s[8].u.dnb ),
    .y(\s[8].u.done )
  );
  g_and \s[8].u.u_k0  (
    .a(\s[8].u.t0 ),
    .b(\s[8].u.q0 ),
    .y(\s[8].u.k0 )
  );
  g_or \s[8].u.u_k01  (
    .a(\s[8].u.k0 ),
    .b(\s[8].u.k1 ),
    .y(\s[8].u.k01 )
  );
  g_and \s[8].u.u_k1  (
    .a(\s[8].u.t1 ),
    .b(\s[8].u.q1 ),
    .y(\s[8].u.k1 )
  );
  g_and \s[8].u.u_k2  (
    .a(\s[8].u.t2 ),
    .b(\s[8].u.q2 ),
    .y(\s[8].u.k2 )
  );
  g_or \s[8].u.u_kc  (
    .a(\s[8].u.kc0 ),
    .b(\s[8].u.kc1 ),
    .y(\s[8].u.kc )
  );
  g_and \s[8].u.u_kc0  (
    .a(\s[7].u.ct ),
    .b(\s[8].u.mct ),
    .y(\s[8].u.kc0 )
  );
  g_and \s[8].u.u_kc1  (
    .a(\s[7].u.cf ),
    .b(\s[8].u.mcf ),
    .y(\s[8].u.kc1 )
  );
  g_or \s[8].u.u_ks  (
    .a(\s[8].u.ks0 ),
    .b(\s[8].u.ks1 ),
    .y(\s[8].u.ks )
  );
  g_and \s[8].u.u_ks0  (
    .a(\s[8].u.st ),
    .b(\s[8].u.mst ),
    .y(\s[8].u.ks0 )
  );
  g_and \s[8].u.u_ks1  (
    .a(\s[8].u.sf ),
    .b(\s[8].u.msf ),
    .y(\s[8].u.ks1 )
  );
  g_and \s[8].u.u_m00  (
    .a(\s[8].u.q0 ),
    .b(x0[8]),
    .y(\s[8].u.m00 )
  );
  g_and \s[8].u.u_m01  (
    .a(\s[8].u.q1 ),
    .b(x0[8]),
    .y(\s[8].u.m01 )
  );
  g_and \s[8].u.u_m02  (
    .a(\s[8].u.q2 ),
    .b(x0[8]),
    .y(\s[8].u.m02 )
  );
  g_and \s[8].u.u_m10  (
    .a(\s[8].u.q0 ),
    .b(x1[8]),
    .y(\s[8].u.m10 )
  );
  g_and \s[8].u.u_m11  (
    .a(\s[8].u.q1 ),
    .b(x1[8]),
    .y(\s[8].u.m11 )
  );
  g_and \s[8].u.u_m12  (
    .a(\s[8].u.q2 ),
    .b(x1[8]),
    .y(\s[8].u.m12 )
  );
  g_nor \s[8].u.u_mcf  (
    .a(\s[7].u.ct ),
    .b(\s[8].u.mct ),
    .y(\s[8].u.mcf )
  );
  g_nor \s[8].u.u_mct  (
    .a(\s[7].u.cf ),
    .b(\s[8].u.mcf ),
    .y(\s[8].u.mct )
  );
  g_nor \s[8].u.u_msf  (
    .a(\s[8].u.st ),
    .b(\s[8].u.mst ),
    .y(\s[8].u.msf )
  );
  g_nor \s[8].u.u_mst  (
    .a(\s[8].u.sf ),
    .b(\s[8].u.msf ),
    .y(\s[8].u.mst )
  );
  g_nor4 \s[8].u.u_q0  (
    .a(\s[8].u.t1 ),
    .b(\s[8].u.t2 ),
    .c(\s[8].u.q1 ),
    .d(\s[8].u.q2 ),
    .y(\s[8].u.q0 )
  );
  g_nor4 \s[8].u.u_q1  (
    .a(\s[8].u.t0 ),
    .b(\s[8].u.t2 ),
    .c(\s[8].u.q0 ),
    .d(\s[8].u.q2 ),
    .y(\s[8].u.q1 )
  );
  g_nor4 \s[8].u.u_q2  (
    .a(\s[8].u.t0 ),
    .b(\s[8].u.t1 ),
    .c(\s[8].u.q0 ),
    .d(\s[8].u.q1 ),
    .y(\s[8].u.q2 )
  );
  g_or \s[8].u.u_sf  (
    .a(\s[8].u.sf0 ),
    .b(\s[8].u.sf1 ),
    .y(\s[8].u.sf )
  );
  g_or \s[8].u.u_sf0  (
    .a(\s[8].u.m00 ),
    .b(\s[8].u.m02 ),
    .y(\s[8].u.sf0 )
  );
  g_or \s[8].u.u_sf1  (
    .a(\s[8].u.m11 ),
    .b(\s[7].u.y0 ),
    .y(\s[8].u.sf1 )
  );
  g_or \s[8].u.u_st  (
    .a(\s[8].u.st0 ),
    .b(\s[8].u.st1 ),
    .y(\s[8].u.st )
  );
  g_or \s[8].u.u_st0  (
    .a(\s[8].u.m01 ),
    .b(\s[8].u.m10 ),
    .y(\s[8].u.st0 )
  );
  g_or \s[8].u.u_st1  (
    .a(\s[8].u.m12 ),
    .b(\s[7].u.zt ),
    .y(\s[8].u.st1 )
  );
  g_and \s[8].u.u_t0  (
    .a(\s[8].u.tsf ),
    .b(\s[8].u.mcf ),
    .y(\s[8].u.t0 )
  );
  g_or \s[8].u.u_t1  (
    .a(\s[8].u.t1r ),
    .b(\s[8].u.t1b ),
    .y(\s[8].u.t1 )
  );
  g_and \s[8].u.u_t1a  (
    .a(\s[8].u.tst ),
    .b(\s[8].u.mcf ),
    .y(\s[8].u.t1a )
  );
  g_and \s[8].u.u_t1b  (
    .a(\s[8].u.tsf ),
    .b(\s[8].u.mct ),
    .y(\s[8].u.t1b )
  );
  g_or \s[8].u.u_t1r  (
    .a(\s[8].u.t1a ),
    .b(rst),
    .y(\s[8].u.t1r )
  );
  g_and \s[8].u.u_t2  (
    .a(\s[8].u.tst ),
    .b(\s[8].u.mct ),
    .y(\s[8].u.t2 )
  );
  g_nor3 \s[8].u.u_tr  (
    .a(\s[8].u.dnb ),
    .b(\s[8].u.wm ),
    .c(dbl),
    .y(\s[8].u.tr )
  );
  g_and \s[8].u.u_tsf  (
    .a(\s[8].u.msf ),
    .b(\s[8].u.tr ),
    .y(\s[8].u.tsf )
  );
  g_and \s[8].u.u_tst  (
    .a(\s[8].u.mst ),
    .b(\s[8].u.tr ),
    .y(\s[8].u.tst )
  );
  c2 \s[8].u.u_wm  (
    .a(\s[8].u.ks ),
    .b(\s[8].u.kc ),
    .q(\s[8].u.wm )
  );
  g_or \s[8].u.u_wq  (
    .a(\s[8].u.k01 ),
    .b(\s[8].u.k2 ),
    .y(\s[8].u.wq )
  );
  g_and \s[8].u.u_y0  (
    .a(\s[8].u.q0 ),
    .b(dbl),
    .y(\s[8].u.y0 )
  );
  g_and \s[8].u.u_y1  (
    .a(\s[8].u.q1 ),
    .b(dbl),
    .y(\s[8].u.y1 )
  );
  g_and \s[8].u.u_y2  (
    .a(\s[8].u.q2 ),
    .b(dbl),
    .y(\s[8].u.y2 )
  );
  g_or \s[8].u.u_zt  (
    .a(\s[8].u.y1 ),
    .b(\s[8].u.y2 ),
    .y(\s[8].u.zt )
  );
  g_or \s[9].u.u_cf  (
    .a(\s[9].u.cf0 ),
    .b(\s[9].u.cf2 ),
    .y(\s[10].u.cif )
  );
  g_or \s[9].u.u_cf0  (
    .a(\s[9].u.m00 ),
    .b(\s[9].u.m01 ),
    .y(\s[9].u.cf0 )
  );
  g_or \s[9].u.u_cf1  (
    .a(\s[10].u.zif ),
    .b(\s[9].u.y1 ),
    .y(\s[9].u.cf1 )
  );
  g_or \s[9].u.u_cf2  (
    .a(\s[9].u.m10 ),
    .b(\s[9].u.cf1 ),
    .y(\s[9].u.cf2 )
  );
  g_or \s[9].u.u_ct  (
    .a(\s[9].u.ct0 ),
    .b(\s[9].u.ct1 ),
    .y(\s[10].u.cit )
  );
  g_or \s[9].u.u_ct0  (
    .a(\s[9].u.m02 ),
    .b(\s[9].u.m11 ),
    .y(\s[9].u.ct0 )
  );
  g_or \s[9].u.u_ct1  (
    .a(\s[9].u.m12 ),
    .b(\s[9].u.y2 ),
    .y(\s[9].u.ct1 )
  );
  g_or \s[9].u.u_dn  (
    .a(\s[9].u.done ),
    .b(\s[9].u.wq ),
    .y(\s[9].u.dn )
  );
  g_nor \s[9].u.u_dnb  (
    .a(\s[9].u.wm ),
    .b(\s[9].u.done ),
    .y(\s[9].u.dnb )
  );
  g_nor \s[9].u.u_done  (
    .a(\s[9].u.wq ),
    .b(\s[9].u.dnb ),
    .y(\s[9].u.done )
  );
  g_and \s[9].u.u_k0  (
    .a(\s[9].u.t0 ),
    .b(\s[9].u.q0 ),
    .y(\s[9].u.k0 )
  );
  g_or \s[9].u.u_k01  (
    .a(\s[9].u.k0 ),
    .b(\s[9].u.k1 ),
    .y(\s[9].u.k01 )
  );
  g_and \s[9].u.u_k1  (
    .a(\s[9].u.t1 ),
    .b(\s[9].u.q1 ),
    .y(\s[9].u.k1 )
  );
  g_and \s[9].u.u_k2  (
    .a(\s[9].u.t2 ),
    .b(\s[9].u.q2 ),
    .y(\s[9].u.k2 )
  );
  g_or \s[9].u.u_kc  (
    .a(\s[9].u.kc0 ),
    .b(\s[9].u.kc1 ),
    .y(\s[9].u.kc )
  );
  g_and \s[9].u.u_kc0  (
    .a(\s[8].u.ct ),
    .b(\s[9].u.mct ),
    .y(\s[9].u.kc0 )
  );
  g_and \s[9].u.u_kc1  (
    .a(\s[8].u.cf ),
    .b(\s[9].u.mcf ),
    .y(\s[9].u.kc1 )
  );
  g_or \s[9].u.u_ks  (
    .a(\s[9].u.ks0 ),
    .b(\s[9].u.ks1 ),
    .y(\s[9].u.ks )
  );
  g_and \s[9].u.u_ks0  (
    .a(\s[9].u.st ),
    .b(\s[9].u.mst ),
    .y(\s[9].u.ks0 )
  );
  g_and \s[9].u.u_ks1  (
    .a(\s[9].u.sf ),
    .b(\s[9].u.msf ),
    .y(\s[9].u.ks1 )
  );
  g_and \s[9].u.u_m00  (
    .a(\s[9].u.q0 ),
    .b(x0[9]),
    .y(\s[9].u.m00 )
  );
  g_and \s[9].u.u_m01  (
    .a(\s[9].u.q1 ),
    .b(x0[9]),
    .y(\s[9].u.m01 )
  );
  g_and \s[9].u.u_m02  (
    .a(\s[9].u.q2 ),
    .b(x0[9]),
    .y(\s[9].u.m02 )
  );
  g_and \s[9].u.u_m10  (
    .a(\s[9].u.q0 ),
    .b(x1[9]),
    .y(\s[9].u.m10 )
  );
  g_and \s[9].u.u_m11  (
    .a(\s[9].u.q1 ),
    .b(x1[9]),
    .y(\s[9].u.m11 )
  );
  g_and \s[9].u.u_m12  (
    .a(\s[9].u.q2 ),
    .b(x1[9]),
    .y(\s[9].u.m12 )
  );
  g_nor \s[9].u.u_mcf  (
    .a(\s[8].u.ct ),
    .b(\s[9].u.mct ),
    .y(\s[9].u.mcf )
  );
  g_nor \s[9].u.u_mct  (
    .a(\s[8].u.cf ),
    .b(\s[9].u.mcf ),
    .y(\s[9].u.mct )
  );
  g_nor \s[9].u.u_msf  (
    .a(\s[9].u.st ),
    .b(\s[9].u.mst ),
    .y(\s[9].u.msf )
  );
  g_nor \s[9].u.u_mst  (
    .a(\s[9].u.sf ),
    .b(\s[9].u.msf ),
    .y(\s[9].u.mst )
  );
  g_nor4 \s[9].u.u_q0  (
    .a(\s[9].u.t1 ),
    .b(\s[9].u.t2 ),
    .c(\s[9].u.q1 ),
    .d(\s[9].u.q2 ),
    .y(\s[9].u.q0 )
  );
  g_nor4 \s[9].u.u_q1  (
    .a(\s[9].u.t0 ),
    .b(\s[9].u.t2 ),
    .c(\s[9].u.q0 ),
    .d(\s[9].u.q2 ),
    .y(\s[9].u.q1 )
  );
  g_nor4 \s[9].u.u_q2  (
    .a(\s[9].u.t0 ),
    .b(\s[9].u.t1 ),
    .c(\s[9].u.q0 ),
    .d(\s[9].u.q1 ),
    .y(\s[9].u.q2 )
  );
  g_or \s[9].u.u_sf  (
    .a(\s[9].u.sf0 ),
    .b(\s[9].u.sf1 ),
    .y(\s[9].u.sf )
  );
  g_or \s[9].u.u_sf0  (
    .a(\s[9].u.m00 ),
    .b(\s[9].u.m02 ),
    .y(\s[9].u.sf0 )
  );
  g_or \s[9].u.u_sf1  (
    .a(\s[9].u.m11 ),
    .b(\s[8].u.y0 ),
    .y(\s[9].u.sf1 )
  );
  g_or \s[9].u.u_st  (
    .a(\s[9].u.st0 ),
    .b(\s[9].u.st1 ),
    .y(\s[9].u.st )
  );
  g_or \s[9].u.u_st0  (
    .a(\s[9].u.m01 ),
    .b(\s[9].u.m10 ),
    .y(\s[9].u.st0 )
  );
  g_or \s[9].u.u_st1  (
    .a(\s[9].u.m12 ),
    .b(\s[8].u.zt ),
    .y(\s[9].u.st1 )
  );
  g_and \s[9].u.u_t0  (
    .a(\s[9].u.tsf ),
    .b(\s[9].u.mcf ),
    .y(\s[9].u.t0 )
  );
  g_or \s[9].u.u_t1  (
    .a(\s[9].u.t1r ),
    .b(\s[9].u.t1b ),
    .y(\s[9].u.t1 )
  );
  g_and \s[9].u.u_t1a  (
    .a(\s[9].u.tst ),
    .b(\s[9].u.mcf ),
    .y(\s[9].u.t1a )
  );
  g_and \s[9].u.u_t1b  (
    .a(\s[9].u.tsf ),
    .b(\s[9].u.mct ),
    .y(\s[9].u.t1b )
  );
  g_or \s[9].u.u_t1r  (
    .a(\s[9].u.t1a ),
    .b(rst),
    .y(\s[9].u.t1r )
  );
  g_and \s[9].u.u_t2  (
    .a(\s[9].u.tst ),
    .b(\s[9].u.mct ),
    .y(\s[9].u.t2 )
  );
  g_nor3 \s[9].u.u_tr  (
    .a(\s[9].u.dnb ),
    .b(\s[9].u.wm ),
    .c(dbl),
    .y(\s[9].u.tr )
  );
  g_and \s[9].u.u_tsf  (
    .a(\s[9].u.msf ),
    .b(\s[9].u.tr ),
    .y(\s[9].u.tsf )
  );
  g_and \s[9].u.u_tst  (
    .a(\s[9].u.mst ),
    .b(\s[9].u.tr ),
    .y(\s[9].u.tst )
  );
  c2 \s[9].u.u_wm  (
    .a(\s[9].u.ks ),
    .b(\s[9].u.kc ),
    .q(\s[9].u.wm )
  );
  g_or \s[9].u.u_wq  (
    .a(\s[9].u.k01 ),
    .b(\s[9].u.k2 ),
    .y(\s[9].u.wq )
  );
  g_and \s[9].u.u_y0  (
    .a(\s[9].u.q0 ),
    .b(dbl),
    .y(\s[10].u.zif )
  );
  g_and \s[9].u.u_y1  (
    .a(\s[9].u.q1 ),
    .b(dbl),
    .y(\s[9].u.y1 )
  );
  g_and \s[9].u.u_y2  (
    .a(\s[9].u.q2 ),
    .b(dbl),
    .y(\s[9].u.y2 )
  );
  g_or \s[9].u.u_zt  (
    .a(\s[9].u.y1 ),
    .b(\s[9].u.y2 ),
    .y(\s[10].u.zit )
  );
  c2 \u_tree.n[10].u  (
    .a(\u_tree.h [20]),
    .b(\u_tree.h [21]),
    .q(\u_tree.h [10])
  );
  c2 \u_tree.n[11].u  (
    .a(\u_tree.h [22]),
    .b(\u_tree.h [23]),
    .q(\u_tree.h [11])
  );
  c2 \u_tree.n[12].u  (
    .a(\u_tree.h [24]),
    .b(\u_tree.h [25]),
    .q(\u_tree.h [12])
  );
  c2 \u_tree.n[13].u  (
    .a(\u_tree.h [26]),
    .b(\u_tree.h [27]),
    .q(\u_tree.h [13])
  );
  c2 \u_tree.n[14].u  (
    .a(\u_tree.h [28]),
    .b(\u_tree.h [29]),
    .q(\u_tree.h [14])
  );
  c2 \u_tree.n[15].u  (
    .a(\u_tree.h [30]),
    .b(\s[0].u.dn ),
    .q(\u_tree.h [15])
  );
  c2 \u_tree.n[16].u  (
    .a(\s[1].u.dn ),
    .b(\s[2].u.dn ),
    .q(\u_tree.h [16])
  );
  c2 \u_tree.n[17].u  (
    .a(\s[3].u.dn ),
    .b(\s[4].u.dn ),
    .q(\u_tree.h [17])
  );
  c2 \u_tree.n[18].u  (
    .a(\s[5].u.dn ),
    .b(\s[6].u.dn ),
    .q(\u_tree.h [18])
  );
  c2 \u_tree.n[19].u  (
    .a(\s[7].u.dn ),
    .b(\s[8].u.dn ),
    .q(\u_tree.h [19])
  );
  c2 \u_tree.n[1].u  (
    .a(\u_tree.h [2]),
    .b(\u_tree.h [3]),
    .q(\u_tree.y )
  );
  c2 \u_tree.n[20].u  (
    .a(\s[9].u.dn ),
    .b(\s[10].u.dn ),
    .q(\u_tree.h [20])
  );
  c2 \u_tree.n[21].u  (
    .a(\s[11].u.dn ),
    .b(\s[12].u.dn ),
    .q(\u_tree.h [21])
  );
  c2 \u_tree.n[22].u  (
    .a(\s[13].u.dn ),
    .b(\s[14].u.dn ),
    .q(\u_tree.h [22])
  );
  c2 \u_tree.n[23].u  (
    .a(\s[15].u.dn ),
    .b(\s[16].u.dn ),
    .q(\u_tree.h [23])
  );
  c2 \u_tree.n[24].u  (
    .a(\s[17].u.dn ),
    .b(\s[18].u.dn ),
    .q(\u_tree.h [24])
  );
  c2 \u_tree.n[25].u  (
    .a(\s[19].u.dn ),
    .b(\s[20].u.dn ),
    .q(\u_tree.h [25])
  );
  c2 \u_tree.n[26].u  (
    .a(\s[21].u.dn ),
    .b(\s[22].u.dn ),
    .q(\u_tree.h [26])
  );
  c2 \u_tree.n[27].u  (
    .a(\s[23].u.dn ),
    .b(\s[24].u.dn ),
    .q(\u_tree.h [27])
  );
  c2 \u_tree.n[28].u  (
    .a(\s[25].u.dn ),
    .b(\s[26].u.dn ),
    .q(\u_tree.h [28])
  );
  c2 \u_tree.n[29].u  (
    .a(\s[27].u.dn ),
    .b(\s[28].u.dn ),
    .q(\u_tree.h [29])
  );
  c2 \u_tree.n[2].u  (
    .a(\u_tree.h [4]),
    .b(\u_tree.h [5]),
    .q(\u_tree.h [2])
  );
  c2 \u_tree.n[30].u  (
    .a(\s[29].u.dn ),
    .b(\s[30].u.dn ),
    .q(\u_tree.h [30])
  );
  c2 \u_tree.n[3].u  (
    .a(\u_tree.h [6]),
    .b(\u_tree.h [7]),
    .q(\u_tree.h [3])
  );
  c2 \u_tree.n[4].u  (
    .a(\u_tree.h [8]),
    .b(\u_tree.h [9]),
    .q(\u_tree.h [4])
  );
  c2 \u_tree.n[5].u  (
    .a(\u_tree.h [10]),
    .b(\u_tree.h [11]),
    .q(\u_tree.h [5])
  );
  c2 \u_tree.n[6].u  (
    .a(\u_tree.h [12]),
    .b(\u_tree.h [13]),
    .q(\u_tree.h [6])
  );
  c2 \u_tree.n[7].u  (
    .a(\u_tree.h [14]),
    .b(\u_tree.h [15]),
    .q(\u_tree.h [7])
  );
  c2 \u_tree.n[8].u  (
    .a(\u_tree.h [16]),
    .b(\u_tree.h [17]),
    .q(\u_tree.h [8])
  );
  c2 \u_tree.n[9].u  (
    .a(\u_tree.h [18]),
    .b(\u_tree.h [19]),
    .q(\u_tree.h [9])
  );
  assign \s[30].u.rst  = rst;
  assign \s[30].u.x0  = x0[30];
  assign \s[30].u.x1  = x1[30];
  assign \s[30].u.xd  = dbl;
  assign \s[30].u.cit  = \s[29].u.ct ;
  assign \s[30].u.cif  = \s[29].u.cf ;
  assign \s[30].u.zit  = \s[29].u.zt ;
  assign \s[30].u.zif  = \s[29].u.y0 ;
  assign \s[30].u.ct  = \s[0].u.cit ;
  assign \s[30].u.cf  = \s[0].u.cif ;
  assign \s[30].u.zt  = \s[0].u.zit ;
  assign \s[30].u.y0  = \s[0].u.zif ;
  assign \s[29].u.rst  = rst;
  assign \s[29].u.x0  = x0[29];
  assign \s[29].u.x1  = x1[29];
  assign \s[29].u.xd  = dbl;
  assign \s[29].u.cit  = \s[28].u.ct ;
  assign \s[29].u.cif  = \s[28].u.cf ;
  assign \s[29].u.zit  = \s[28].u.zt ;
  assign \s[29].u.zif  = \s[28].u.y0 ;
  assign \s[28].u.rst  = rst;
  assign \s[28].u.x0  = x0[28];
  assign \s[28].u.x1  = x1[28];
  assign \s[28].u.xd  = dbl;
  assign \s[28].u.cit  = \s[27].u.ct ;
  assign \s[28].u.cif  = \s[27].u.cf ;
  assign \s[28].u.zit  = \s[27].u.zt ;
  assign \s[28].u.zif  = \s[27].u.y0 ;
  assign \s[27].u.rst  = rst;
  assign \s[27].u.x0  = x0[27];
  assign \s[27].u.x1  = x1[27];
  assign \s[27].u.xd  = dbl;
  assign \s[27].u.cit  = \s[26].u.ct ;
  assign \s[27].u.cif  = \s[26].u.cf ;
  assign \s[27].u.zit  = \s[26].u.zt ;
  assign \s[27].u.zif  = \s[26].u.y0 ;
  assign \s[26].u.rst  = rst;
  assign \s[26].u.x0  = x0[26];
  assign \s[26].u.x1  = x1[26];
  assign \s[26].u.xd  = dbl;
  assign \s[26].u.cit  = \s[25].u.ct ;
  assign \s[26].u.cif  = \s[25].u.cf ;
  assign \s[26].u.zit  = \s[25].u.zt ;
  assign \s[26].u.zif  = \s[25].u.y0 ;
  assign \s[25].u.rst  = rst;
  assign \s[25].u.x0  = x0[25];
  assign \s[25].u.x1  = x1[25];
  assign \s[25].u.xd  = dbl;
  assign \s[25].u.cit  = \s[24].u.ct ;
  assign \s[25].u.cif  = \s[24].u.cf ;
  assign \s[25].u.zit  = \s[24].u.zt ;
  assign \s[25].u.zif  = \s[24].u.y0 ;
  assign \s[24].u.rst  = rst;
  assign \s[24].u.x0  = x0[24];
  assign \s[24].u.x1  = x1[24];
  assign \s[24].u.xd  = dbl;
  assign \s[24].u.cit  = \s[23].u.ct ;
  assign \s[24].u.cif  = \s[23].u.cf ;
  assign \s[24].u.zit  = \s[23].u.zt ;
  assign \s[24].u.zif  = \s[23].u.y0 ;
  assign \s[23].u.rst  = rst;
  assign \s[23].u.x0  = x0[23];
  assign \s[23].u.x1  = x1[23];
  assign \s[23].u.xd  = dbl;
  assign \s[23].u.cit  = \s[22].u.ct ;
  assign \s[23].u.cif  = \s[22].u.cf ;
  assign \s[23].u.zit  = \s[22].u.zt ;
  assign \s[23].u.zif  = \s[22].u.y0 ;
  assign \s[22].u.rst  = rst;
  assign \s[22].u.x0  = x0[22];
  assign \s[22].u.x1  = x1[22];
  assign \s[22].u.xd  = dbl;
  assign \s[22].u.cit  = \s[21].u.ct ;
  assign \s[22].u.cif  = \s[21].u.cf ;
  assign \s[22].u.zit  = \s[21].u.zt ;
  assign \s[22].u.zif  = \s[21].u.y0 ;
  assign \s[21].u.rst  = rst;
  assign \s[21].u.x0  = x0[21];
  assign \s[21].u.x1  = x1[21];
  assign \s[21].u.xd  = dbl;
  assign \s[21].u.cit  = \s[20].u.ct ;
  assign \s[21].u.cif  = \s[20].u.cf ;
  assign \s[21].u.zit  = \s[20].u.zt ;
  assign \s[21].u.zif  = \s[20].u.y0 ;
  assign \s[20].u.rst  = rst;
  assign \s[20].u.x0  = x0[20];
  assign \s[20].u.x1  = x1[20];
  assign \s[20].u.xd  = dbl;
  assign \s[20].u.cit  = \s[19].u.ct ;
  assign \s[20].u.cif  = \s[19].u.cf ;
  assign \s[20].u.zit  = \s[19].u.zt ;
  assign \s[20].u.zif  = \s[19].u.y0 ;
  assign \s[19].u.rst  = rst;
  assign \s[19].u.x0  = x0[19];
  assign \s[19].u.x1  = x1[19];
  assign \s[19].u.xd  = dbl;
  assign \s[19].u.cit  = \s[18].u.ct ;
  assign \s[19].u.cif  = \s[18].u.cf ;
  assign \s[19].u.zit  = \s[18].u.zt ;
  assign \s[19].u.zif  = \s[18].u.y0 ;
  assign \s[18].u.rst  = rst;
  assign \s[18].u.x0  = x0[18];
  assign \s[18].u.x1  = x1[18];
  assign \s[18].u.xd  = dbl;
  assign \s[18].u.cit  = \s[17].u.ct ;
  assign \s[18].u.cif  = \s[17].u.cf ;
  assign \s[18].u.zit  = \s[17].u.zt ;
  assign \s[18].u.zif  = \s[17].u.y0 ;
  assign \s[17].u.rst  = rst;
  assign \s[17].u.x0  = x0[17];
  assign \s[17].u.x1  = x1[17];
  assign \s[17].u.xd  = dbl;
  assign \s[17].u.cit  = \s[16].u.ct ;
  assign \s[17].u.cif  = \s[16].u.cf ;
  assign \s[17].u.zit  = \s[16].u.zt ;
  assign \s[17].u.zif  = \s[16].u.y0 ;
  assign \s[16].u.rst  = rst;
  assign \s[16].u.x0  = x0[16];
  assign \s[16].u.x1  = x1[16];
  assign \s[16].u.xd  = dbl;
  assign \s[16].u.cit  = \s[15].u.ct ;
  assign \s[16].u.cif  = \s[15].u.cf ;
  assign \s[16].u.zit  = \s[15].u.zt ;
  assign \s[16].u.zif  = \s[15].u.y0 ;
  assign \s[15].u.rst  = rst;
  assign \s[15].u.x0  = x0[15];
  assign \s[15].u.x1  = x1[15];
  assign \s[15].u.xd  = dbl;
  assign \s[15].u.cit  = \s[14].u.ct ;
  assign \s[15].u.cif  = \s[14].u.cf ;
  assign \s[15].u.zit  = \s[14].u.zt ;
  assign \s[15].u.zif  = \s[14].u.y0 ;
  assign \s[14].u.rst  = rst;
  assign \s[14].u.x0  = x0[14];
  assign \s[14].u.x1  = x1[14];
  assign \s[14].u.xd  = dbl;
  assign \s[14].u.cit  = \s[13].u.ct ;
  assign \s[14].u.cif  = \s[13].u.cf ;
  assign \s[14].u.zit  = \s[13].u.zt ;
  assign \s[14].u.zif  = \s[13].u.y0 ;
  assign \s[13].u.rst  = rst;
  assign \s[13].u.x0  = x0[13];
  assign \s[13].u.x1  = x1[13];
  assign \s[13].u.xd  = dbl;
  assign \s[13].u.cit  = \s[12].u.ct ;
  assign \s[13].u.cif  = \s[12].u.cf ;
  assign \s[13].u.zit  = \s[12].u.zt ;
  assign \s[13].u.zif  = \s[12].u.y0 ;
  assign \s[12].u.rst  = rst;
  assign \s[12].u.x0  = x0[12];
  assign \s[12].u.x1  = x1[12];
  assign \s[12].u.xd  = dbl;
  assign \s[12].u.cit  = \s[11].u.ct ;
  assign \s[12].u.cif  = \s[11].u.cf ;
  assign \s[12].u.zit  = \s[11].u.zt ;
  assign \s[12].u.zif  = \s[11].u.y0 ;
  assign \s[11].u.rst  = rst;
  assign \s[11].u.x0  = x0[11];
  assign \s[11].u.x1  = x1[11];
  assign \s[11].u.xd  = dbl;
  assign \s[11].u.cit  = \s[10].u.ct ;
  assign \s[11].u.cif  = \s[10].u.cf ;
  assign \s[11].u.zit  = \s[10].u.zt ;
  assign \s[11].u.zif  = \s[10].u.y0 ;
  assign \s[10].u.rst  = rst;
  assign \s[10].u.x0  = x0[10];
  assign \s[10].u.x1  = x1[10];
  assign \s[10].u.xd  = dbl;
  assign \s[9].u.rst  = rst;
  assign \s[9].u.x0  = x0[9];
  assign \s[9].u.x1  = x1[9];
  assign \s[9].u.xd  = dbl;
  assign \s[9].u.cit  = \s[8].u.ct ;
  assign \s[9].u.cif  = \s[8].u.cf ;
  assign \s[9].u.zit  = \s[8].u.zt ;
  assign \s[9].u.zif  = \s[8].u.y0 ;
  assign \s[9].u.ct  = \s[10].u.cit ;
  assign \s[9].u.cf  = \s[10].u.cif ;
  assign \s[9].u.zt  = \s[10].u.zit ;
  assign \s[9].u.y0  = \s[10].u.zif ;
  assign \s[8].u.rst  = rst;
  assign \s[8].u.x0  = x0[8];
  assign \s[8].u.x1  = x1[8];
  assign \s[8].u.xd  = dbl;
  assign \s[8].u.cit  = \s[7].u.ct ;
  assign \s[8].u.cif  = \s[7].u.cf ;
  assign \s[8].u.zit  = \s[7].u.zt ;
  assign \s[8].u.zif  = \s[7].u.y0 ;
  assign \s[7].u.rst  = rst;
  assign \s[7].u.x0  = x0[7];
  assign \s[7].u.x1  = x1[7];
  assign \s[7].u.xd  = dbl;
  assign \s[7].u.cit  = \s[6].u.ct ;
  assign \s[7].u.cif  = \s[6].u.cf ;
  assign \s[7].u.zit  = \s[6].u.zt ;
  assign \s[7].u.zif  = \s[6].u.y0 ;
  assign \s[6].u.rst  = rst;
  assign \s[6].u.x0  = x0[6];
  assign \s[6].u.x1  = x1[6];
  assign \s[6].u.xd  = dbl;
  assign \s[6].u.cit  = \s[5].u.ct ;
  assign \s[6].u.cif  = \s[5].u.cf ;
  assign \s[6].u.zit  = \s[5].u.zt ;
  assign \s[6].u.zif  = \s[5].u.y0 ;
  assign \s[5].u.rst  = rst;
  assign \s[5].u.x0  = x0[5];
  assign \s[5].u.x1  = x1[5];
  assign \s[5].u.xd  = dbl;
  assign \s[5].u.cit  = \s[4].u.ct ;
  assign \s[5].u.cif  = \s[4].u.cf ;
  assign \s[5].u.zit  = \s[4].u.zt ;
  assign \s[5].u.zif  = \s[4].u.y0 ;
  assign \s[4].u.rst  = rst;
  assign \s[4].u.x0  = x0[4];
  assign \s[4].u.x1  = x1[4];
  assign \s[4].u.xd  = dbl;
  assign \s[4].u.cit  = \s[3].u.ct ;
  assign \s[4].u.cif  = \s[3].u.cf ;
  assign \s[4].u.zit  = \s[3].u.zt ;
  assign \s[4].u.zif  = \s[3].u.y0 ;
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
  assign \u_tree.d  = { \s[30].u.dn , \s[29].u.dn , \s[28].u.dn , \s[27].u.dn , \s[26].u.dn , \s[25].u.dn , \s[24].u.dn , \s[23].u.dn , \s[22].u.dn , \s[21].u.dn , \s[20].u.dn , \s[19].u.dn , \s[18].u.dn , \s[17].u.dn , \s[16].u.dn , \s[15].u.dn , \s[14].u.dn , \s[13].u.dn , \s[12].u.dn , \s[11].u.dn , \s[10].u.dn , \s[9].u.dn , \s[8].u.dn , \s[7].u.dn , \s[6].u.dn , \s[5].u.dn , \s[4].u.dn , \s[3].u.dn , \s[2].u.dn , \s[1].u.dn , \s[0].u.dn  };
  assign \u_tree.h [1] = \u_tree.y ;
  assign \u_tree.h [61:31] = { \s[30].u.dn , \s[29].u.dn , \s[28].u.dn , \s[27].u.dn , \s[26].u.dn , \s[25].u.dn , \s[24].u.dn , \s[23].u.dn , \s[22].u.dn , \s[21].u.dn , \s[20].u.dn , \s[19].u.dn , \s[18].u.dn , \s[17].u.dn , \s[16].u.dn , \s[15].u.dn , \s[14].u.dn , \s[13].u.dn , \s[12].u.dn , \s[11].u.dn , \s[10].u.dn , \s[9].u.dn , \s[8].u.dn , \s[7].u.dn , \s[6].u.dn , \s[5].u.dn , \s[4].u.dn , \s[3].u.dn , \s[2].u.dn , \s[1].u.dn , \s[0].u.dn  };
  assign dn = { \s[30].u.dn , \s[29].u.dn , \s[28].u.dn , \s[27].u.dn , \s[26].u.dn , \s[25].u.dn , \s[24].u.dn , \s[23].u.dn , \s[22].u.dn , \s[21].u.dn , \s[20].u.dn , \s[19].u.dn , \s[18].u.dn , \s[17].u.dn , \s[16].u.dn , \s[15].u.dn , \s[14].u.dn , \s[13].u.dn , \s[12].u.dn , \s[11].u.dn , \s[10].u.dn , \s[9].u.dn , \s[8].u.dn , \s[7].u.dn , \s[6].u.dn , \s[5].u.dn , \s[4].u.dn , \s[3].u.dn , \s[2].u.dn , \s[1].u.dn , \s[0].u.dn  };
  assign y2 = { \s[30].u.y2 , \s[29].u.y2 , \s[28].u.y2 , \s[27].u.y2 , \s[26].u.y2 , \s[25].u.y2 , \s[24].u.y2 , \s[23].u.y2 , \s[22].u.y2 , \s[21].u.y2 , \s[20].u.y2 , \s[19].u.y2 , \s[18].u.y2 , \s[17].u.y2 , \s[16].u.y2 , \s[15].u.y2 , \s[14].u.y2 , \s[13].u.y2 , \s[12].u.y2 , \s[11].u.y2 , \s[10].u.y2 , \s[9].u.y2 , \s[8].u.y2 , \s[7].u.y2 , \s[6].u.y2 , \s[5].u.y2 , \s[4].u.y2 , \s[3].u.y2 , \s[2].u.y2 , \s[1].u.y2 , \s[0].u.y2  };
  assign y1 = { \s[30].u.y1 , \s[29].u.y1 , \s[28].u.y1 , \s[27].u.y1 , \s[26].u.y1 , \s[25].u.y1 , \s[24].u.y1 , \s[23].u.y1 , \s[22].u.y1 , \s[21].u.y1 , \s[20].u.y1 , \s[19].u.y1 , \s[18].u.y1 , \s[17].u.y1 , \s[16].u.y1 , \s[15].u.y1 , \s[14].u.y1 , \s[13].u.y1 , \s[12].u.y1 , \s[11].u.y1 , \s[10].u.y1 , \s[9].u.y1 , \s[8].u.y1 , \s[7].u.y1 , \s[6].u.y1 , \s[5].u.y1 , \s[4].u.y1 , \s[3].u.y1 , \s[2].u.y1 , \s[1].u.y1 , \s[0].u.y1  };
  assign y0 = { \s[0].u.zif , \s[29].u.y0 , \s[28].u.y0 , \s[27].u.y0 , \s[26].u.y0 , \s[25].u.y0 , \s[24].u.y0 , \s[23].u.y0 , \s[22].u.y0 , \s[21].u.y0 , \s[20].u.y0 , \s[19].u.y0 , \s[18].u.y0 , \s[17].u.y0 , \s[16].u.y0 , \s[15].u.y0 , \s[14].u.y0 , \s[13].u.y0 , \s[12].u.y0 , \s[11].u.y0 , \s[10].u.y0 , \s[10].u.zif , \s[8].u.y0 , \s[7].u.y0 , \s[6].u.y0 , \s[5].u.y0 , \s[4].u.y0 , \s[3].u.y0 , \s[2].u.y0 , \s[1].u.y0 , \s[0].u.y0  };
  assign zt = { \s[0].u.zit , \s[29].u.zt , \s[28].u.zt , \s[27].u.zt , \s[26].u.zt , \s[25].u.zt , \s[24].u.zt , \s[23].u.zt , \s[22].u.zt , \s[21].u.zt , \s[20].u.zt , \s[19].u.zt , \s[18].u.zt , \s[17].u.zt , \s[16].u.zt , \s[15].u.zt , \s[14].u.zt , \s[13].u.zt , \s[12].u.zt , \s[11].u.zt , \s[10].u.zt , \s[10].u.zit , \s[8].u.zt , \s[7].u.zt , \s[6].u.zt , \s[5].u.zt , \s[4].u.zt , \s[3].u.zt , \s[2].u.zt , \s[1].u.zt , \s[0].u.zt  };
  assign cf = { \s[0].u.cif , \s[29].u.cf , \s[28].u.cf , \s[27].u.cf , \s[26].u.cf , \s[25].u.cf , \s[24].u.cf , \s[23].u.cf , \s[22].u.cf , \s[21].u.cf , \s[20].u.cf , \s[19].u.cf , \s[18].u.cf , \s[17].u.cf , \s[16].u.cf , \s[15].u.cf , \s[14].u.cf , \s[13].u.cf , \s[12].u.cf , \s[11].u.cf , \s[10].u.cf , \s[10].u.cif , \s[8].u.cf , \s[7].u.cf , \s[6].u.cf , \s[5].u.cf , \s[4].u.cf , \s[3].u.cf , \s[2].u.cf , \s[1].u.cf , \s[0].u.cf  };
  assign ct = { \s[0].u.cit , \s[29].u.ct , \s[28].u.ct , \s[27].u.ct , \s[26].u.ct , \s[25].u.ct , \s[24].u.ct , \s[23].u.ct , \s[22].u.ct , \s[21].u.ct , \s[20].u.ct , \s[19].u.ct , \s[18].u.ct , \s[17].u.ct , \s[16].u.ct , \s[15].u.ct , \s[14].u.ct , \s[13].u.ct , \s[12].u.ct , \s[11].u.ct , \s[10].u.ct , \s[10].u.cit , \s[8].u.ct , \s[7].u.ct , \s[6].u.ct , \s[5].u.ct , \s[4].u.ct , \s[3].u.ct , \s[2].u.ct , \s[1].u.ct , \s[0].u.ct  };
  assign r2 = \s[30].u.y2 ;
  assign r1 = \s[30].u.y1 ;
  assign r0 = \s[0].u.zif ;
  assign ack = \u_tree.y ;
endmodule
