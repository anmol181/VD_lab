set -e
set -x

rex -dp_comm_string 1,vlsilab-client60.eced.svnit.ac.in,42089 -V -m -pd -I# -tech /tools/cadence/FOUNDRY/analog/180nm/pv/assura/rcx_RF -map p2elayermapfile -N NET -e2 -Ply np_rPOLYterm -rP res.mod -mp mprexaJtkoMD np_rM1term::mt1_cut - rVia1,1,x rPSDcont,1,t rPOLYcont,1,T rNSDcont,1,t - L2T0,1,I

rex -dp_comm_string 2,vlsilab-client60.eced.svnit.ac.in,42089 -V -m -pd -I# -tech /tools/cadence/FOUNDRY/analog/180nm/pv/assura/rcx_RF -map p2elayermapfile -N NET -e2 -Ply np_rPOLYterm -rP res.mod -mp mprexabz3Zqc np_rPOLYterm::poly_cut - PMOS_MOS_27_mgvia,1,z NMOS_MOS_21_mgvia,1,z rPOLYcont,1,x

rex -dp_comm_string 3,vlsilab-client60.eced.svnit.ac.in,42089 -V -m -pd -I# -tech /tools/cadence/FOUNDRY/analog/180nm/pv/assura/rcx_RF -map p2elayermapfile -N NET -e2 -Ply np_rPOLYterm -rP res.mod -mp mprexaQRJA7X np_rM2term::mt2_cut - rVia1,1,T - L1T0,1,I

rexmerge -V -N NET -n mprexabz3Zqc,mprexaJtkoMD,mprexaQRJA7X -b np_rPOLYterm::Rnp_rPOLYterm.dev2,np_rM1term::Rnp_rM1term.dev2,np_rM2term::Rnp_rM2term.dev2 -l ,L2T0,L1T0 np_rPOLYterm.res,np_rM1term.res,np_rM2term.res

