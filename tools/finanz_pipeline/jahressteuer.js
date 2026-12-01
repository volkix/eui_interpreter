/* 
Aktuelle Steuerdaten können der PAP Liste des BMF entnommen werden. Die Module haben hier teilweise eine andere Bezeichnung! 
*/



var STEUERJAHR=2026;
var HAUSHALTFREI=4260;
var KINDFREI=9756;
var KFB=0;
var GRUNDFREIBETRAG=12348;
var KZTAB=1;

/********************************************************************************/
/* Ermittlung der festen Tabellenfreibeträge (ohne Vorsorgepauschale) */
function TABELLENFREIBETRAEGE()
{

	KZTAB=1;SAP = 0;HFB = 0;ANP=1230;

	switch(STKL)
	{
	case 1:
	SAP = 36;
	KFB = ZKF * KINDFREI;
	break;

	case 2:
	SAP = 36;HFB = HAUSHALTFREI;
	KFB = ZKF * KINDFREI;
	break;

	case 3:
	SAP=36;KZTAB=2;
	KFB = ZKF * KINDFREI;
	break;

	case 4:
	SAP = 36;
	KFB = ZKF * KINDFREI/ 2;	
	
	break;
	case 5: 
	KFB = 0;SAP=36;
	break;
	case 6:
	ANP=0;KFB = 0;
	break;
	}

	ZTABFB=HFB+ANP+SAP;
	return ZTABFB;
}
/********************************************************************************/


/********************************************************************************/
/* Ermittlung der Jahreslohnsteuer */
function JAHRESSTEUER()
{
var x;
	if (ZVE < 1)
		{ZVE = 0;x = 0;}
	else
		{
		x=Math.floor(ZVE/KZTAB); 
	}
if (STKL < 5) ST=STEUERBERECHNUNG(x);else ST=mst5_6(x);
ST=ST*KZTAB;
}
/********************************************************************************/



/********************************************************************************/

function mst5_6(x) /* Lohnsteuer für die Steuerklassen V und VI */
{

W1STKL5=14071;
W2STKL5=34939;
W3STKL5=222260;



	var zzx,zx,ST,VERGL,HOCH;
	zzx = x;
	if (zzx > W2STKL5) 
		{
		zx = W2STKL5;
		ST=UP56(zx);
		ST = Math.floor(ST + (Math.min(zzx,W3STKL5) - W2STKL5) * 0.42);
		ST = Math.floor(ST + Math.max(zzx-W3STKL5,0) * 0.45);
		}
	else
	{
		zx = zzx;
		ST=UP56(zx);
		if (zzx > W1STKL5)
		{
			  VERGL = ST;
			  zx = W1STKL5;
			  ST=UP56(zx);
			  HOCH = Math.floor(ST + (zzx -W1STKL5) * 0.42);
			  if (HOCH < VERGL)
			  	ST = HOCH;
			  else 
			  	ST = VERGL;
		}
	}
	
	return ST;	
}
/********************************************************************************/



/********************************************************************************/
function UP56(zx)
{
var ST,ST1,ST2,x,mist,diff;

	x = zx * 1.25;
	ST=STEUERBERECHNUNG(x); 
	ST1 = ST;
	x = zx * 0.75;
	ST=STEUERBERECHNUNG(x); 
	ST2 = ST;
	diff = (ST1 - ST2) * 2;
	mist = Math.floor(zx * 0.14);

if (mist > diff) 
		ST = mist;
	else
		ST = diff;
	return ST;
}
/********************************************************************************/


/********************************************************************************/



function STEUERBERECHNUNG(x) /* 2026 */
{
grundfrei=12348;
if (x < grundfrei+1)ST = 0;

else if (x < 17799){y = (x - grundfrei) / 10000;
ST = (914.51*y+1400)*y;}

else if (x < 69879){z = (x - 17799) / 10000;
ST=(173.10*z+2397)*z+1034.87;}

else if (x <  277826)
ST = x * 0.42 - 11135.63;

else ST = x * 0.45 - 19470.38;
return Math.floor(ST)
}



/********************************************************************************/

/********************************************************************************/
/* Vorsorgeanrechnung */
/* Eingabe: Jahresbrutto,KVFLAG (false oder true), RVFLAG (false oder true)*/


function JVS(x1,x2,x3)
{

var x1,x2,x3;	
var VP1,VP2,VSP_1,VSP_2,VSK; 

if (STKL==3)VSK=3000;else VSK=1900;

VP1=x1;if (VP1>KPGRENZ)VP1=KPGRENZ;
VP2=x1;if (VP2>ARBGRENZ)VP2=ARBGRENZ;

x=VP1*((kv_satz/2-0.3+kvz_satz/2+PV/2+PV23+PVS)/100);






y=VP1*0.12;if (y>VSK)y=VSK;

if (x2==true)VSP_1=Math.max(x,y)
if (x2==false)
	{
	VSP_1=VP1*0.12;
	if (STKL==3)
		{
		if (VSP_1>VSK)VSP_1=VSK;
		}
		else
		{
		if (VSP_1>1900)VSP_1=1900;
		}
	}

if (x3==true)VSP_2=VP2*RV/200;else VSP_2=0;

VSP=Math.ceil(VSP_1+VSP_2);
return VSP;
}
/********************************************************************************/



/********************************************************************************/
function SOLIBERECHNUNG(x)
{
var JW, SOLZFREI;
var SOLZJ, SOLZMIN;

	ST=x;
	SOLZFREI = 20350 * KZTAB;

	if (ST > SOLZFREI)
	{
	SOLZJ =Math.floor(ST * 5.5)/100;
	SOLZMIN = (ST - SOLZFREI) * 0.119;
		
	if (SOLZMIN < SOLZJ) SOLZJ = SOLZMIN;

	}
	else SOLZJ = 0;

return SOLZJ;

}
/********************************************************************************/



