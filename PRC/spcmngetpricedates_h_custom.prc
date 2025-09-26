CREATE OR REPLACE PROCEDURE spCmnGetPriceDates_h_custom
(
IPTXNDATE               IN  SYSPARAMTBL.DATETODAY%TYPE
,IPMODULEID             IN  UNITHOLDERTBL.MODULEID%TYPE
,IPFUNDID               IN  FUNDDEMOGRAPHICSTBL.FUNDID%TYPE
,IPRULEEFFECTIVEDATE    IN  FUNDDEMOGRAPHICSTBL.RULEEFFECTIVEDATE%TYPE
,IPTRANSACTIONTYPE      IN  SPECIFICFUNDPRICEDATESETUPTBL.TRANSACTIONTYPE%TYPE
,IPPRICEDATE            IN  CONSOLIDATEDTXNTBL.FROMPRICEDATE%TYPE
,IPWHATFOR              IN VARCHAR2
,OPERRORCODE            OUT SPRESULTTBL.ERRORCODE%TYPE
,OPERRORMSG             OUT SPRESULTTBL.DESCRIPTION%TYPE
,OPERRORNUMBER          OUT SPRESULTTBL.ERRORNUMBER%TYPE
,OPERRORPROC            OUT SPRESULTTBL.PROCEDURENAME%TYPE
,OPPRICEDATE            OUT SYSPARAMTBL.DATETODAY%TYPE
,OPVALIDPRICE           OUT VARCHAR2
)
AS
/*------------------------------------------------------------------------------------------
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright © 1995 - 2023  Oracle and/or its affiliates.  All rights reserved.
**
** No part of this work may be reproduced, stored in a retrieval system,
** adopted or transmitted in any form or by any means, electronic, mechanical, photographic,
** graphic, optic recording or otherwise, translated in any language or computer language,
** without the prior written permission of Oracle and/or its affiliates.
**
**
** Oracle Financial Services Software Limited.
** Oracle Park, Off Western Express Highway,
** Goregaon (East),
** Mumbai - 400 063, India.
------------------------------------------------------------------------------------------
*/
/*
**  Created By                : Joseph Raju Kurien
**  Last modified on          : 04-May-2016
**  Last Modified Reason      : HSBC J2EE upgrade

**  Modified By                : Chandrakanth
**  Last modified on          : 16-Jul-2019
**  Last Modified Reason      : NVL for the field tPriceOrTxnDatefrom has been chnaged from ‘P’ to ‘T’ so that if No Switch Lag maintenance is done system will assign IpPriceDate.

*****************************************************************************/
PKGERROR                SPRESULTTBL%ROWTYPE;
PKTXNDATE               SYSPARAMTBL.DATETODAY%TYPE:=IPTXNDATE;
PKOUTPRICEDATE          SYSPARAMTBL.DATETODAY%TYPE;
PKGOUTPRICEDAY          BOOLEAN;
PKFUNDID                FUNDDEMOGRAPHICSTBL.FUNDID%TYPE:=IPFUNDID;
PKMODULEID              UNITHOLDERTBL.MODULEID%TYPE:=IPMODULEID;
PKCUTOFFFREQ            SPECIFICFUNDPRICEDATESETUPTBL.PRICEFREQUENCY%TYPE;
PKCUTOFFMONTH           INTEGER;
PKCUTOFFWEEK            INTEGER;
PKCUTOFFDAY             INTEGER;
PKPRICEDAY              INTEGER;
PKLAGADD                INTEGER :=1;
PKRULEEFFECTIVEDATE     FUNDDEMOGRAPHICSTBL.RULEEFFECTIVEDATE%TYPE:=IPRULEEFFECTIVEDATE;
PKTRANSACTIONTYPE       SPECIFICFUNDPRICEDATESETUPTBL.TRANSACTIONTYPE%TYPE:=IPTRANSACTIONTYPE;
PKCUTOFFHAPPENED        BOOLEAN:=FALSE;
PKPRICEDATE             CONSOLIDATEDTXNTBL.FROMPRICEDATE%TYPE := IPPRICEDATE;
PKGSPECIFICPRICEDATA    SPECIFICFUNDPRICEDATESETUPTBL%ROWTYPE;
GETPRICEERR             EXCEPTION;
PKHOLIDAYRULE           SPECIFICFUNDPRICEDATESETUPTBL.HOLIDAYRULE%TYPE;
PKCALENDARBASIS         SPECIFICFUNDPRICEDATESETUPTBL.CALENDARBASIS%TYPE;
TCUTOFFDATE         	SYSPARAMTBL.DATETODAY%TYPE;
TENTITYTYPE             HOLIDAYTBL.ENTITYTYPE%TYPE;
TENTITYID               HOLIDAYTBL.ENTITYID%TYPE;
--Keerthi :: R13 SONAR Changes
--commenting unused variable
--OPADHOCPRICEDATE        SYSPARAMTBL.DATETODAY%TYPE;
OPADHOCPRICEDAY         VARCHAR2(1);
LV_DUMMY_DT  			DATE;
--Joseph for HSBC upgrade start
tOutPriceDate			sysparamtbl.datetoday%type; --Narmada@HSBC FCIS 6.3 UAT/320 On 15-Nov-2006
tPSInPriceAfterPsOut    ClientCtryTbl.FunctionApplicable%Type; --Vazeem@HSBC FCIS6.5 UAT/1521
--Vipul@HSBC FCIS 6.5 CR 2243 Starts
tCounter     Number(2);
txnMonth     Number(2);
pkdealingcutoffdays  specificfpdatesetuptbl_custom.DEALINGCUTOFFDAYS%TYPE;
--Vipul@HSBC FCIS 6.5 CR 2243 Ends
ipRefType	ConsolidatedTxnTbl.RefType%Type;
pkgPSInPriceAfterPsOut	INTEGER := 2;
tPriceDate              Sysparamtbl.datetoday%type;
--Keerthi :: R13 SONAR Changes
--commenting unused variable
--tValidPrice             Varchar2(1);
tForwardPricing         SpecificFundPriceDateSetupTbl.ForwardPricing%TYPE := 0;
--Keerthi :: R13 SONAR Changes
--commenting unused variable
--tDealingDate            Date;
tPSOutPriceDate         DATE;
tSwitchCutOff    	    CLIENTCTRYTBL.FUNCTIONAPPLICABLE%TYPE;
tDEFSODATES				Clientctrytbl.Functionapplicable%Type;
pkAFSSpecific           CLIENTCTRYTBL.FUNCTIONAPPLICABLE%TYPE;
pkgFUNDPRICEHOLREQ 		clientctrytbl.functionapplicable%type;
tPseudoCmnPriceDt       ClientCtryTbl.FunctionApplicable%Type;
--Keerthi :: R13 SONAR Changes
--commenting unused variable
--tToRuleEffectiveDate    Date;
tSubREFDate         	FundDemographicstbl.Ruleeffectivedate%Type;	
tSwitchLag				pseudoswitchlagdettbl.SwitchLag%TYPE;	
tPSLAGOPTION			pseudoswitchlagdettbl.PSLAGOPTION%type;
tCalendarBasis			pseudoswitchlagdettbl.CalendarBasis%TYPE;
--Keerthi :: R13 SONAR Changes
--commenting unused variables
--tHolidayentitytype		VARCHAR2(1);
--tHolidayentityId		EntityBaseTbl.Entityid%type;
--Joseph for HSBC upgrade end
--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1592 :: Salonee :: 04-Aug-2016 :: Start
--Keerthi :: R13 SONAR Changes
--commenting unused variables
--tPSLagDate				ConsolidatedTxnTbl.FromPriceDate%TYPE := NULL;
--tNextWorkDate			SysParamTbl.DateToday%TYPE;
--tHoliday				NUMBER := 0;
--tPreviousWorkDate		SysParamTbl.DateToday%TYPE;
--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1592 :: Salonee :: 04-Aug-2016 :: End
v_pricehdcount			Number := 0;
tPriceOrTxnDate			PseudoSwitchLagHdrTbl_Custom.DerivationIndicator%Type;
PkgUKHSBCSPECIFIC		CLIENTCTRYTBL.FUNCTIONCODE%TYPE :=2; --FCIS_12.4.0.0.0$HSBCUKTA_R6::Sprint19:: UKTA 10621 :: SRI TATINI :: 16-Jul-2019 
tCreateSwitcin			CLIENTCTRYTBL.FUNCTIONCODE%TYPE :=0;--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 	
--GLOBALTA-17394 :: Switch-in pricedate Fix :: Sujith M.G :: 25-Sep-2022 :: Starts
tSWOCUTOFF   SpecificFundPriceDateSetuptbl.cutoffday%Type;
--GLOBALTA-17394 :: Switch-in pricedate Fix :: Sujith M.G :: 25-Sep-2022 :: Ends
--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-32770 / HSSIS-31454 :: Joseph R K :: 28-Nov-2023 START
--Rolling back changes done as part of HSSIS-31454 initial requirement that was dropped after delivery.
--tLASTPRICEFOR05			CLIENTCTRYTBL.FUNCTIONAPPLICABLE%TYPE:=2; --FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-31454 :: Joseph R K :: 30-Oct-2023
--New requirement changes done under HSSIS-32770
tXFRDATEALIGN			CLIENTCTRYAMCTBL_CUSTOM.FUNCTIONAPPLICABLE%TYPE:=2;
tAmcID					CLIENTCTRYAMCTBL_CUSTOM.AMCID%TYPE;
--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-32770 / HSSIS-31454 :: Joseph R K :: 28-Nov-2023 END

PROCEDURE DBG(P_MSG VARCHAR2)  IS
L_MSG     VARCHAR2(32767);
BEGIN
L_MSG := 'spCmnGetPriceDates_h_custom ==> '||P_MSG;
DEBUG.PR_DEBUG('CV' ,L_MSG);
END DBG;

FUNCTION SFACTUALWEEK(P_DATE    SYSPARAMTBL.DATETODAY%TYPE)
RETURN DATE
AS
	SUCCESS                 EXCEPTION;
	ERROR                   EXCEPTION;
	TTEMPDATE               SYSPARAMTBL.DATETODAY%TYPE;
	TOUTDATE                SYSPARAMTBL.DATETODAY%TYPE;
	TSTR                    VARCHAR2(20);
	TDAY                    INTEGER;
BEGIN
	TSTR        := TO_CHAR(P_DATE,'mm/yyyy');
	TSTR        := '01/' || TSTR;
	TTEMPDATE   := TO_DATE(TSTR, 'dd/mm/yyyy');
	TDAY        := TO_NUMBER(TO_CHAR(TTEMPDATE,'D'));
	TOUTDATE := P_DATE + (TDAY -1);
	IF TO_NUMBER(TO_CHAR(TOUTDATE, 'MM')) <> TO_NUMBER(TO_CHAR(P_DATE, 'MM')) THEN
		TOUTDATE := LAST_DAY(TTEMPDATE);
	END IF;
	RAISE SUCCESS;
EXCEPTION
	WHEN SUCCESS THEN
		PKGERROR.ERRORCODE      := 'I-SUCCESS';
		RETURN TOUTDATE;
	WHEN ERROR THEN
		PKGERROR.ERRORCODE      := 'I-SUCCESS';
		RETURN NULL;
	WHEN OTHERS THEN
		PKGERROR.ERRORCODE      := 'E-SQLERR';
		PKGERROR.DESCRIPTION    := 'error in general exception of sfactualweek ' || SUBSTR(SQLERRM,1,100);
		PKGERROR.ERRORNUMBER    := '20058';
		PKGERROR.PROCEDURENAME  := 'sfactualweek';
		PKGOUTPRICEDAY          := FALSE;
		RETURN NULL;
END SFACTUALWEEK;


PROCEDURE SPGETPRICEDATES(P_DATE        SYSPARAMTBL.DATETODAY%TYPE)
AS
	TDATE                       SYSPARAMTBL.DATETODAY%TYPE;
	GETPRICEDTERR               EXCEPTION;
BEGIN

	DBG('select from specificfundpricedatestbl ,fundid,date,type: '||PKFUNDID||'  , '||P_DATE||'  ,  '||PKTRANSACTIONTYPE);

	BEGIN

		SELECT PRICEDATE
		INTO TDATE
		FROM TRADECYCLEOVERRIDETBL
		WHERE FUNDID = PKFUNDID
		AND TRANSACTIONTYPE = PKTRANSACTIONTYPE
		AND P_DATE BETWEEN FROMDATE AND TODATE;

		DBG('Override Trade Cycle Not maintained : Price Date is ' ||TDATE );
		EXCEPTION
			WHEN OTHERS THEN
			DBG('Override Trade Cycle Not maintained for transaction type');
			BEGIN
				SELECT PRICEDATE
				INTO TDATE
				FROM TRADECYCLEOVERRIDETBL
				WHERE FUNDID = PKFUNDID
				AND TRANSACTIONTYPE ='AL'
				AND TRANSACTIONTYPE = PKTRANSACTIONTYPE
				AND P_DATE BETWEEN FROMDATE AND TODATE;
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
				DBG('Override Trade Cycle Not maintained - no data found');
				NULL;
				WHEN OTHERS THEN
				DBG('Override Trade Cycle Not maintained '||SQLERRM);
				NULL;
			END;
		END;

		IF TDATE IS NULL THEN

			SELECT MIN(EFFECTIVEDATE)
			INTO TDATE
			FROM SPECIFICFUNDPRICEDATESTBL
			WHERE FUNDID = PKFUNDID
			AND EFFECTIVEDATE >= P_DATE;

		END IF;

		Dbg('tdate'||tdate);

		--Joseph for HSBC upgrade start
		--Vazeem@HSBC FCIS6.5 UAT/1779 Start
		--IF TDATE IS NULL THEN
		Dbg('tdate--->'||tdate);
		Dbg('pkcutofffreq--->'||pkcutofffreq);
		if tdate is null OR pkcutofffreq = 'Q' then
		--Vazeem@HSBC FCIS6.5 UAT/1779 End
		--Joseph for HSBC upgrade end

			DBG('pkgSpecificPriceData.fundid '||PKGSPECIFICPRICEDATA.FUNDID);
			IF PKGSPECIFICPRICEDATA.FUNDID IS NULL THEN
				SELECT *
				INTO PKGSPECIFICPRICEDATA
				FROM SPECIFICFUNDPRICEDATESETUPTBL
				WHERE FUNDID = PKFUNDID
				AND RULEEFFECTIVEDATE = PKRULEEFFECTIVEDATE
				AND FORWARDPRICING <> 0
				AND ROWNUM < 2;
			END IF;
			
			--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-32770 / HSSIS-31454 :: Joseph R K :: 28-Nov-2023 START
			--Rolling back changes done as part of HSSIS-31454 initial requirement that was dropped after delivery.			
			/*
			--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-31454 :: Joseph R K :: 30-Oct-2023 : Start
			--For Non-daily funds, on Enrich/Save of transfer transaction, system derives FromPriceDate as forward pricedate.
			--However, on transfer allocation, system derives the pricedate (Allocationtbl.Pricedate) as the actual available last price date (not system generated and available in SPECIFICFUNDPRICEDATESTBL).
			--It is required that on Enrich/Save as well system shows the actual available pricedate that it is going to be used to allocate as well.
			--below logic is pulled from spcmntaskrecurcutoff_h_custom.SPGETPRICEDATES (spcmntaskrecurcutoff_h_custom.SPGETPRICEDATES is called during transfer allocation to derive Allocationtbl.Pricedate).
			
			spCmnCheckClientCtry('LASTPRICEFOR05',tLASTPRICEFOR05,IPMODULEID);
			Dbg('tLASTPRICEFOR05=>'||tLASTPRICEFOR05);
			Dbg('PKTRANSACTIONTYPE=>'||PKTRANSACTIONTYPE);
			Dbg('ipRefType=>'||ipRefType);
			Dbg('PKGSPECIFICPRICEDATA.PRICEFREQUENCY=>'||PKGSPECIFICPRICEDATA.PRICEFREQUENCY);		 

			
			IF NVL(tLASTPRICEFOR05,0) <> 0 AND NVL(PKTRANSACTIONTYPE,'#') = '05' AND PKGSPECIFICPRICEDATA.PRICEFREQUENCY <> 'D' THEN			
				Dbg('PKFUNDID=>'||PKFUNDID);
				Dbg('P_DATE=>'||P_DATE);
				BEGIN					
					SELECT MAX(EFFECTIVEDATE)
					INTO PKOUTPRICEDATE
					FROM FUNDPRICEHDRTBL A
					WHERE FUNDID = PKFUNDID
					AND EFFECTIVEDATE <= P_DATE
					AND AUTH_STAT = 'A'
					AND (EXISTS(SELECT 1 FROM SPECIFICFUNDPRICEDATESTBL
								WHERE FUNDID = A.FUNDID
								AND EFFECTIVEDATE = A.EFFECTIVEDATE) 
						OR EXISTS(SELECT 1 FROM FUNDADHOCPRICEDATESTBL
								WHERE FUNDID = A.FUNDID
								AND ADHOCPRICEDATE = A.EFFECTIVEDATE
								AND RECORD_STAT = 'O'
								AND FORREPORTING = 0
								AND AUTH_STAT = 'A'
								AND TRANSACTIONTYPE = '05')
						);
				EXCEPTION
					WHEN OTHERS THEN
						Dbg('Error while getting pricedate for transfers');
						RAISE GETPRICEDTERR;
				END;		
				Dbg('PKOUTPRICEDATE=>'||PKOUTPRICEDATE);					
				
			ELSE --for all other transactiontypes lets use existing logic
			--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-31454 :: Joseph R K :: 30-Oct-2023 : End
			*/
			--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-32770 / HSSIS-31454 :: Joseph R K :: 28-Nov-2023 END			

				DBG('before calling pkgSpecificPriceData.fundid '||PKGSPECIFICPRICEDATA.FUNDID);
				SPGETFORWARDPRICEDATE (P_DATE
									,IPMODULEID
									,IPFUNDID
									,PKGSPECIFICPRICEDATA.PRICEFREQUENCY
									,PKGSPECIFICPRICEDATA.CALENDARBASIS
									,PKGSPECIFICPRICEDATA.PRICEMONTH
									,PKGSPECIFICPRICEDATA.PRICEWEEK
									,PKGSPECIFICPRICEDATA.PRICEDAY
									,PKGSPECIFICPRICEDATA.HOLIDAYRULE
									,PKGSPECIFICPRICEDATA.LASTWORKINGDAY
									,PKGERROR.ERRORCODE
									,PKGERROR.DESCRIPTION
									,PKGERROR.ERRORNUMBER
									,PKGERROR.PROCEDURENAME
									,PKOUTPRICEDATE);
				Dbg('PKOUTPRICEDATE after calling SPGETFORWARDPRICEDATE is :: ' || PKOUTPRICEDATE);

				IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
					RAISE GETPRICEDTERR;
				END IF;			
			--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-32770 / HSSIS-31454 :: Joseph R K :: 28-Nov-2023 START
			--Rolling back changes done as part of HSSIS-31454 initial requirement that was dropped after delivery.	
			/*
			--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-31454 :: Joseph R K :: 30-Oct-2023 : Start
			END IF; 
			--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-31454 :: Joseph R K :: 30-Oct-2023 : End
			*/
			--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-32770 / HSSIS-31454 :: Joseph R K :: 28-Nov-2023 END
		ELSE
			PKOUTPRICEDATE  := TDATE;
		END IF;

		DBG('success from spgetpricedates');
		PKGERROR.ERRORCODE      := 'I-SUCCESS';
EXCEPTION
	WHEN GETPRICEDTERR THEN
		RETURN;

	WHEN NO_DATA_FOUND THEN
		DBG('no data from spgetpricedates');
		PKGERROR.ERRORCODE      := 'E-NOTFOUND';
		PKGERROR.DESCRIPTION    := 'No data found ';
		PKGERROR.ERRORNUMBER    := '20037';
		PKGERROR.PROCEDURENAME  := 'spgetpricedates';
		RETURN;
	WHEN OTHERS THEN
		DBG('when otherss of spgetpricedates');
		PKGERROR.ERRORCODE      := 'E-SQLERR';
		PKGERROR.DESCRIPTION    := 'error in general exception of spCmnGetPriceDates_h_custom ' || SUBSTR(SQLERRM,1,100);
		PKGERROR.ERRORNUMBER    := '20058';
		PKGERROR.PROCEDURENAME  := 'spgetpricedates';
		RETURN;
END SPGETPRICEDATES;

PROCEDURE SPDAY
AS
	TDAY        INTEGER;
	BACK        EXCEPTION;
BEGIN

    DBG('pktxndate in spday   '||PKTXNDATE);
    TDAY := TO_NUMBER(TO_CHAR(PKTXNDATE, 'D'));
    DBG('tday in spday   '||TDAY);

	--Joseph for HSBC upgrade start
	--IF TDAY <= PKCUTOFFDAY THEN
	--Binoy HSBC UAT/3304 start
	IF tday < pkcutoffday OR tday >= pkpriceday THEN
		--Binoy HSBC UAT/3304 end
		--Joseph for HSBC upgrade end
		DBG('pkcutoffday  in spday   1    '||PKCUTOFFDAY);
		DBG('tday in spday   1 '||TDAY);

		PKCUTOFFHAPPENED := FALSE;
		DBG('pkCutOffHappened is false');
    ELSE
        DBG('pkcutoffday  in spday   2    '||PKCUTOFFDAY);
	    DBG('tday in spday   2 '||TDAY);
        PKCUTOFFHAPPENED := TRUE;
        DBG('pkCutOffHappened is true');
    END IF;
	PKGERROR.ERRORCODE      := 'I-SUCCESS';

EXCEPTION
	WHEN BACK THEN
		PKGERROR.ERRORCODE      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		PKGERROR.ERRORCODE      := 'E-SQLERR';
		PKGERROR.DESCRIPTION    := 'error in general exception of spCmnGetPriceDates_h_custom ' || SUBSTR(SQLERRM,1,100);
		PKGERROR.ERRORNUMBER    := '20058';
		PKGERROR.PROCEDURENAME  := 'spday';
		PKGOUTPRICEDAY          := FALSE;
		RETURN;
END SPDAY;


PROCEDURE SPWEEK(P_WEEK         INTEGER)
AS
	BACK        EXCEPTION;
BEGIN

	DBG('p_week , pkcutoffweek:' || P_WEEK || PKCUTOFFWEEK);

	IF P_WEEK < PKCUTOFFWEEK THEN
		PKCUTOFFHAPPENED := FALSE;
	END IF;

	IF P_WEEK > PKCUTOFFWEEK THEN
		PKCUTOFFHAPPENED := TRUE;
	END IF;

	IF P_WEEK = PKCUTOFFWEEK THEN
		SPDAY;
	END IF;


	PKGERROR.ERRORCODE      := 'I-SUCCESS';
EXCEPTION
	WHEN BACK THEN
		PKGERROR.ERRORCODE      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		PKGERROR.ERRORCODE      := 'E-SQLERR';
		PKGERROR.DESCRIPTION    := 'error in general exception of spCmnGetPriceDates_h_custom ' || SUBSTR(SQLERRM,1,100);
		PKGERROR.ERRORNUMBER    := '20058';
		PKGERROR.PROCEDURENAME  := 'spweek';
		PKGOUTPRICEDAY          := FALSE;
		RETURN;
END SPWEEK;

PROCEDURE SPMONTH(P_MONTH           INTEGER)
AS
	BACK        EXCEPTION;
	TWEEK       INTEGER;
BEGIN


	DBG('______p_month___' || P_MONTH);
	DBG('______pkcutoffmonth___' || PKCUTOFFMONTH);

	IF P_MONTH < PKCUTOFFMONTH THEN
		PKCUTOFFHAPPENED := FALSE;
	END IF;

	IF P_MONTH > PKCUTOFFMONTH THEN
		PKCUTOFFHAPPENED := TRUE;
	END IF;

	IF P_MONTH = PKCUTOFFMONTH THEN
		TWEEK := TO_NUMBER(TO_CHAR(SFACTUALWEEK(PKTXNDATE), 'W'));
		SPWEEK(TWEEK);
	END IF;

	PKGERROR.ERRORCODE      := 'I-SUCCESS';
EXCEPTION
	WHEN BACK THEN
		PKGERROR.ERRORCODE      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		PKGERROR.ERRORCODE      := 'E-SQLERR';
		PKGERROR.DESCRIPTION    := 'error in general exception of spCmnGetPriceDates_h_custom ' || SUBSTR(SQLERRM,1,100);
		PKGERROR.ERRORNUMBER    := '20058';
		PKGERROR.PROCEDURENAME  := 'spmonth';
		PKGOUTPRICEDAY          := FALSE;
		RETURN;
END SPMONTH;

PROCEDURE SPCUTOFF
AS
	TQUARTER            INTEGER;
	TMONTH              INTEGER;
	TWEEK               INTEGER;
	--Keerthi :: R13 SONAR Changes
	--commenting unused variable
	--TDAY                INTEGER;
	BACK                EXCEPTION;
BEGIN


	IF NVL(PKCUTOFFFREQ, '~') = '~' THEN
		PKCUTOFFHAPPENED := FALSE;
	END IF;

	DBG('pkcutofffreq:'||PKCUTOFFFREQ);
	IF PKCUTOFFFREQ = 'W' THEN
	DBG('Inside spCmnGetPriceDates procedure');
		SPDAY;
	END IF;

	IF PKCUTOFFFREQ = 'F' THEN
		TWEEK := TO_NUMBER(TO_CHAR(SFACTUALWEEK(PKTXNDATE), 'W'));
		IF TWEEK IN (3,4) THEN
			TWEEK := TWEEK -2;
		END IF;
		SPWEEK(TWEEK);
	END IF;

	IF PKCUTOFFFREQ = 'M' THEN
		TWEEK := TO_NUMBER(TO_CHAR(SFACTUALWEEK(PKTXNDATE), 'W'));
		SPWEEK(TWEEK);
	END IF;

	IF PKCUTOFFFREQ = 'Q' THEN
		TMONTH := TO_NUMBER(TO_CHAR(PKTXNDATE, 'MM'));
		TQUARTER := TO_NUMBER(TO_CHAR(PKTXNDATE, 'Q'));
		TMONTH := TMONTH - ((TQUARTER-1)*3);
		SPMONTH(TMONTH);
	END IF;


	IF PKCUTOFFFREQ = 'H' THEN

		TMONTH := TO_NUMBER(TO_CHAR(PKTXNDATE, 'MM'));
		IF TMONTH > 6 THEN
			TMONTH := TMONTH - 6;
		END IF;

		SPMONTH(TMONTH);
	END IF;


	IF PKCUTOFFFREQ = 'Y' THEN
		TMONTH := TO_NUMBER(TO_CHAR(PKTXNDATE, 'MM'));
		SPMONTH(TMONTH);
	END IF;
	PKGERROR.ERRORCODE      := 'I-SUCCESS';

	DBG('Successfull from spcutoff:' );
EXCEPTION
	WHEN BACK THEN
		PKGERROR.ERRORCODE      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		PKGERROR.ERRORCODE      := 'E-SQLERR';
		PKGERROR.DESCRIPTION    := 'error in general exception of spCmnGetPriceDates_h_custom ' || SUBSTR(SQLERRM,1,100);
		PKGERROR.ERRORNUMBER    := '20058';
		PKGERROR.PROCEDURENAME  := 'spcutoff';
		PKGOUTPRICEDAY          := FALSE;
		RETURN;
END SPCUTOFF;
-------------------------------------------------------------------------------------------------------

BEGIN
    Dbg('Inside spCmnGetPriceDates_h_custom procedure');
	--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: Starts
	spCmnCheckClientCtry('CREATESWITCHIN',tCreateSwitcin,IPMODULEID);
	--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: Ends
	/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
	-- existing code is been moved here
	-- In case of Pseudo switch IN, all variables (from price date) is already derived in spFmgGenPseudoSwitch_h_Custom hence no need to recalculate.
	-- even for auto redemption case price date will same as txn date
	IF 	(
		 pkgTxnBll_Custom.pkgPSCalledFrom 	= 'NONNOTIONALPSEUDO' 
		 AND 
		 ipTransactionType 					= '02'
		 AND NVL(ipRefType,'~') <> 'BB'
		)
		OR
		(
		 pkgTransaction_h_Custom.pkgAutoRedemptionTxn 	= 'Y'
		 AND
		 ipTransactionType 								= '03'
		 AND NVL(ipRefType,'~') <> 'BB'
		)
	THEN
		Dbg ('Call is from spFmgGenPseudoSwitch_h_Custom to generate switch sibscription leg.');
		OPERRORCODE     := 'I-SUCCESS';
		OPERRORMSG      := 'Activity Completed Successfully';
		OPERRORNUMBER   := 20056;
		OPERRORPROC     := 'spCmnGetPriceDates_h_custom';
		OPPRICEDATE     := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
		RETURN;
	END IF;
	/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
    Dbg('Txn Date: ' || IPTXNDATE || ' Fund ID: ' || IPFUNDID || ' Transaction Type: ' || IPTRANSACTIONTYPE || ' Price Date: ' || IPPRICEDATE);
	--Joseph for HSBC upgrade start
	DBG('ipWHATFOR-->'||ipWHATFOR);
	--FCIS_12.1.0.0.0$HSBCHK_R3 :: IUT :: #467 :: Nagaraju B :: 21-Apr-2017 :: Start
	--ipRefType := pkgTxnBll_custom.ipReftype;
	ipRefType := NVL(pkgTxnBll_custom.ipReftype,pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.RefType);
	--FCIS_12.1.0.0.0$HSBCHK_R3 :: IUT :: #467 :: Nagaraju B :: 21-Apr-2017 :: End
	Dbg('ipRefType-->'||ipRefType);

	Dbg('pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionDate----->'||pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionDate);
	Dbg('IPTXNDATE----->'||IPTXNDATE);
	Dbg('PKTXNDATE----->'||PKTXNDATE);
	Dbg('Rule Eff Date1:: ' || PKRULEEFFECTIVEDATE);
	DBG('What is getting Derived ???'||pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.FROMPRICEDATE);
	DBG('DEALING DATE ???????'||pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.DealingDate);
	DBg('*****************************************************************************************************Started Price derivation ***********************************************************************');

	spCmnCheckClientCtry('PSINDATEAFTROUT',pkgPSInPriceAfterPsOut,pkmoduleid);
	Dbg('pkgPSInPriceAfterPsOut--->'||pkgPSInPriceAfterPsOut);
	-- FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Switch Trade Date : Ajay Raina :: 15-June-2011 START
	spCmnCheckClientCtry('SWITCHINCUTOFF',tSwitchCutOff,pkmoduleid);
	Dbg('tSwitchCutOff--->'||tSwitchCutOff);
	-- FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Switch Trade Date : Ajay Raina :: 15-June-2011 END
	--<FCIS 6.5.0.0.0$HSBCHK_R46 CR2735 -- Thulasiram.s  Starts >--
	spCmnCheckClientCtry('DEFSODATES',tDEFSODATES,pkmoduleid);
	Dbg('tDEFSODATES--->'||tDEFSODATES);
	--<FCIS 6.5.0.0.0$HSBCHK_R46 CR2735 -- Thulasiram.s  Ends >--
	spCmnCheckClientCtry('AFSSPECIFIC',pkAFSSPECIFIC,pkmoduleid);
	Dbg('pkAFSSPECIFIC--->'||pkAFSSPECIFIC);
	spCmnCheckClientCtry('FUNDPRICEHOLREQ', pkgFUNDPRICEHOLREQ,pkmoduleid);
	Dbg('pkgFUNDPRICEHOLREQ'||pkgFUNDPRICEHOLREQ);
        Dbg('ipTransactionType '||ipTransactionType);
        Dbg('pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.DealingDate '||pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.DealingDate);

	IF ipTransactionType IN ('01','02','03','04','05') THEN

		IF pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.DealingDate IS NULL Then
			--Check whether the fund is Forward pricing fund or not.
			BEGIN
				SELECT ForwardPricing into tForwardPricing
				FROM SpecificFundPriceDateSetUpTbl A
				WHERE A.FundID = pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.FundId
				AND A.TransactionType = ipTransactionType
				--Balki - Feb 2007 - BM - Start
				And RuleEffectiveDate = pkgTransactionBll.pkgFDR.RuleEffectiveDate;
				--And A.AUTH_STAT = tAuthType;
				/*
				AND A.RuleEffectiveDate =
										(SELECT MAX(RuleEffectiveDate) FROM FundDemographicsTbl B
										WHERE A.FundID = B.FundID AND B.AUTH_STAT = 'A'
										AND B.RuleEffectiveDate <= pkgTxn.v_consolidatedtxntbl.TransactionDate )
				AND A.AUTH_STAT = 'A';*/
				--Balki - Feb 2007 - BM - End
				IF tForwardPricing <> 0 THEN
					--Vazeem@HSBC FCIS6.5 UAT/1521 Start
					--FCIS_12.4.0.0.0$HSBCUKTA_R6::Sprint19:: UKTA 10621 :: SRI TATINI :: 16-Jul-2019 :: Starts
					Dbg('pkgUKHSBCSPECIFIC::'||pkgUKHSBCSPECIFIC);
					IF NVL(pkgUKHSBCSPECIFIC,'2') = 2 THEN
						spCmnCheckClientCtry('UKHSBCSPECIFIC',pkgUKHSBCSPECIFIC,pkgGlobal.ModuleId);
						DBG('pkgUKHSBCSPECIFIC>>'||pkgUKHSBCSPECIFIC);
					END IF;
					--FCIS_12.4.0.0.0$HSBCUKTA_R6::Sprint19:: UKTA 10621 :: SRI TATINI :: 16-Jul-2019 :: Ends
					IF pkgPSInPriceAfterPsOut <> 0 AND ipTransactionType = '02' AND pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.RefType = 'PS' 
					--FCIS_12.4.0.0.0$HSBCUKTA_R6::Sprint19:: UKTA 10621 :: SRI TATINI :: 16-Jul-2019 :: Starts
					AND Nvl(pkgUKHSBCSPECIFIC,0) = 0 THEN
					--CREATING PROBLEM IF WE ENRICH DURING A MODIFY	
					--FCIS_12.4.0.0.0$HSBCUKTA_R6::Sprint19:: UKTA 10621 :: SRI TATINI :: 16-Jul-2019 :: Ends	
						--Tarun@HSBC UAT/522 Changes 18-Jan-2019 Start
						IF NVL(IPWHATFOR,'~') <> 'EM' THEN
						--Tarun@HSBC UAT/522 Changes 18-Jan-2019 End
							BEGIN
							DBG(' tPSOutPriceDate   1 '||tPSOutPriceDate);
							DBG(' PKTXNDATE   1 '||PKTXNDATE);
								SELECT FROMPRICEDATE INTO tPSOutPriceDate
								FROM  CONSOLIDATEDTXNTBL
								WHERE TRANSACTIONNUMBER = pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.ReferenceNumber
								AND   TRANSACTIONTYPE = '03' AND REFTYPE = 'PS';
							EXCEPTION
								WHEN NO_DATA_FOUND THEN
									Dbg('inside no data found...');
									tPSOutPriceDate := PKTXNDATE;
								WHEN OTHERS THEN
									DBG('In When Others ');
									DBG('tPSOutPriceDate 2  '||tPSOutPriceDate);
									DBG('PKTXNDATE  2 '||PKTXNDATE);
									--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: Start
									--tPSOutPriceDate := pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionDate;
									tPSOutPriceDate := PKTXNDATE;
									--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: End
							END;
							--FCIS_12.4.0.0.0$HSBCHK_R10.5 - Keerthi :: IUT Issue 126 :: Starts
							--for all the cases, transaction date should be assigned to price date
							--otherwise, for example, 03 PS txn date is 2nd Jul, and PS lag is 2, 02 PS txn date will be 4th July.
							--suppose, price cutoff is 1 day, from price date will be 3rd July and the same will be assigned to sub price date
							--This is wrong as subscription price date(3rd July) becomes less that subscription txn date(4th July)
							Dbg('tPSOutPriceDate :'||tPSOutPriceDate);
							Dbg('pkTxnDate :'||pkTxnDate);
							Dbg('IPPRICEDATE :'||IPPRICEDATE);
							--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: Starts
							IF pkTxnDate < IPPRICEDATE AND tCreateSwitcin <> 0 THEN
								pkTxnDate := IPPRICEDATE;
							END IF;
							--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: Ends
							IF tPSOutPriceDate < pkTxnDate THEN
								tPSOutPriceDate := PKTXNDATE;
							END IF;
							Dbg('tPSOutPriceDate HELL:'||tPSOutPriceDate);
							--FCIS_12.4.0.0.0$HSBCHK_R10.5 - Keerthi :: IUT Issue 126 :: Ends
						--Tarun@HSBC UAT/522 Changes 18-Jan-2019 Start
						ELSIF NVL(IPWHATFOR,'~') = 'EM' THEN
							tPSOutPriceDate := PKTXNDATE;
						--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
						ELSE
							Dbg('Inside Else');
						--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends
						END IF;
						--Tarun@HSBC UAT/522 Changes 18-Jan-2019 End
						tPSOutPriceDate := PKTXNDATE;
					ELSE
						DBG(' tPSOutPriceDate   4'||tPSOutPriceDate);
						DBG(' PKTXNDATE   4'||PKTXNDATE);
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: Start
						--tPSOutPriceDate := pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionDate;
						tPSOutPriceDate := PKTXNDATE;
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: End
					END IF;
					DBG(' tPSOutPriceDate   5'||tPSOutPriceDate);
					DBG(' PKTXNDATE   5'||PKTXNDATE);
					pktxndate := tPSOutPriceDate;	--Joseph added for HSBC upgrade
					--Vazeem@HSBC FCIS6.5 UAT/1521 End
					DBG(' tPSOutPriceDate   6'||tPSOutPriceDate);
					DBG(' PKTXNDATE  6'||PKTXNDATE);
				END IF;

			EXCEPTION
				WHEN NO_DATA_FOUND THEN
					--pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.DealingDate  :=  pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionDate  ;
					Dbg('No data found for ForwardPricing when in spCmnGetPriceDates_h_custom');
				WHEN OTHERS THEN
					--pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.DealingDate  :=  pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionDate  ;
					Dbg('When others for ForwardPricing when in spCmnGetPriceDates_h_custom'||SQLERRM);
			END;
		END IF;
		---------------------------------------------
		Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate--->'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate);
		Dbg('Fund ID is ' || IPFUNDID);
		Dbg(ipTransactionType);
		Dbg(pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType);
		If pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate IS NOT NULL Then
			--AFS Retro Hari@Blore 24/11/2005 (Prathish@AFS-LIVE5.7/644 - 21-Dec-2004 - Start)
			--Vazeem@HSBC FCIS6.1 UT#49 On 18-Feb-2006 Start
			spCmnCheckClientCtry('PSEUDOCMNPRICE',tPseudoCmnPriceDt,pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID);
			Dbg('tPseudoCmnPriceDt-->'||tPseudoCmnPriceDt);

			--IF (pkgTxn.TransactionType = '03' AND pkgTxn.RefType = 'PS' AND pkgTxn.SubscriptionFundID IS NOT NULL) THEN
			IF (ipTransactionType = '03' AND pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType = 'PS'
				AND pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID IS NOT NULL And tPseudoCmnPriceDt <> 0) THEN

				Dbg('pkgTxn.TransactionType'||ipTransactionType);
				Dbg('pkgTxn.RefType '||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType );
				Dbg('pkgTxn.FundID'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID);
				Dbg('pkgTxn.SubscriptionFundID'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID);

				--Kiran Start Retro For HSBC-SGP Migration on 04/08/2008 >>
				--Vasuki@AFS-LIVE5.10/328(CR90) On 18/Jan/2005 Start
				--If From and To PriceDates are overriden in Front End, It will be sent with ipWhatFor = 'V'
				--then From and To Price Dates should be Validated only for Valid Price Date.

				--IF pkOvrrideSwitchInPrice = 'Y' Then        --This field/flag is now available in consolidatedtxntbl_custom
				Dbg('pkgTxnCustom.v_constxncustom.OVERRIDESWITCHINPRICEDATE--->'||pkgTxnBll_custom.pkgTxnCustom.v_constxncustom.OVERRIDESWITCHINPRICEDATE);
				IF pkgTxnBll_custom.pkgTxnCustom.v_constxncustom.OVERRIDESWITCHINPRICEDATE = 'Y' Then

					pktxndate  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
					pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
					pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID;
					pkRuleEffectiveDate := pkgtransactionbll.pkgFDR.RuleEffectiveDate;
					pkTransactionType   := '03';
					pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;

					Begin
						Select MAX(RuleEffectiveDate) Into tSubREFDate
						From FundDemographicsTbl
						Where FundID = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID
						--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
						--And Auth_stat = 'A'
						AND ONCE_AUTH ='Y' AND RECORD_STAT ='O'
						--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: Start
						--And RuleEffectiveDate <= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionDate;
						And RuleEffectiveDate <= PKTXNDATE;
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: End
					Exception
						When Others Then
							operrorcode      := 'E-INVTOPRICEDATE';
							operrormsg    	 := 'Not a valid To Price date for the To Fund';
							operrornumber    :=  90083;
							operrorproc  	 := 'spValidateTransaction-'||To_Char(tSubREFDate,'dd/mm/yyyy');
							--pr_log_error(g_function_id,g_Source,pkgError.Errorcode,pkgError.Description);
							--Return False;
							Return;
					End;
					Dbg('tSubREFDate--->'||tSubREFDate);

					pktxndate  			:= pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate;
					pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
					pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID;
					pkRuleEffectiveDate := tSubREFDate;
					pkTransactionType   := '02';
					pkPriceDate         := pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate;

					--Narmada @AFS-LIVE5.10/CR90(328) On 04/Apr/2006 Start  <<
					--<FCIS 6.5.0.0.0$HSBCHK_R46 CR2735 -- Thulasiram.s  Starts >--
					Dbg('tDEFSODATES-->'||tDEFSODATES);
					--IF (pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.DealingDate > pkgPseudoSwitchDetailsData(1).SubscriptionPriceDate) AND tDEFSODATES <> 0 THEN
					IF (pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.DealingDate > pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate) AND tDEFSODATES <> 0 THEN
						pktxndate  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.DealingDate;
						pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
						pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID;
						pkRuleEffectiveDate := tSubREFDate;
						pkTransactionType   := '02';
						pkPriceDate         := pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate;
					END IF;
					--<FCIS 6.5.0.0.0$HSBCHK_R46 CR2735 -- Thulasiram.s  Ends >--
					--Narmada @AFS-LIVE5.10/CR90(328) On 04/Apr/2006 End >>

				END IF; --Vasuki@AFS-LIVE5.10/328(CR90) On 18/Jan/2005

			--the below has gone into spCmnGetPriceDates_h_custom
			--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT2 R5 :: #741 :: TANMAY :: 05-FEB-2018 :: 44 added as RIS also has to go by LAG maintained.
			--	ELSIF (ipTransactionType = '02' AND pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType = 'PS') THEN
			--Tarun@HSBC UAT/365 Changes 01-Jun-2018 Start
			--ELSIF (ipTransactionType = '02' AND pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType IN ('PS','44')) THEN	
			ELSIF (ipTransactionType = '02' AND pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType IN ('PS','44','BB')) THEN	
			--Tarun@HSBC UAT/365 Changes 01-Jun-2018 End
				Dbg('This is switch subscription condition.....');
				Dbg('pkgTxn.TransactionType'||ipTransactionType);
				Dbg('pkgTxn.RefType '||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType );
				Dbg('pkgTxnAddInfo.TxnMode-A-' || pkgtransactionbll.pkgTxnAddInfo.TxnMode);

				--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT2 :: #690 ::Tanmay:: 03-JAN-17 :: eXCEPTION hANDLING IS DONE SINCE IT WAS ERRORING OUT HERE spCmnGetSettlementDt_h_Custom THIS PROC IS NOT CALLED WHICH IN TURN IMPACTS THE eXCHANGE RATE.
				BEGIN
					pktxndate := pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionTransactionDate;
				EXCEPTION WHEN
					NO_DATA_FOUND THEN
						--Tarun@HSBC UAT/323 Changes 15-Mar-2018 Start
						--Row fetched more than 1
						--SELECT SubscriptionTransactionDate
						SELECT MAX(SubscriptionTransactionDate)
						--Tarun@HSBC UAT/323 Changes 15-Mar-2018 End
						INTO pktxndate
						from pseudoswitchdetailstbl
						WHERE referencenumber = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ReferenceNumber;
				END;
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT2 :: #690 ::Tanmay:: 03-JAN-17 :: ENDS.
				Dbg('Price dateeeeee ' || pkPriceDate);
				Dbg('pktxndate dateeeeee ' || pktxndate);
				
				--Tarun@HSBC UAT/322 Changes 15-Mar-2018 Start
				--Below code moved up
				spGetPseudoSwitchLag_h_Custom(pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Fundid,pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID,tSwitchLag,tPSLAGOPTION,tCalendarBasis, tPriceOrTxnDate);
				
				Dbg('tSwitchLag--->'||tSwitchLag);
				Dbg('tPSLagOption--->'||tPSLagOption);
				Dbg('tCalendarBasis--->'||tCalendarBasis);
				Dbg('tPriceOrTxnDate--->'||tPriceOrTxnDate);
				Dbg('tPriceOrTxnDate--->'||tPriceOrTxnDate);
				--Tarun@HSBC UAT/322 Changes 15-Mar-2018 End
        
				If pkgtransactionbll.pkgTxnAddInfo.TxnMode NOT IN ('8', '2') Then	--Vazeem@HSBC FCIS6.5 UAT/2370
					--Vazeem@HSBC FCIS6.5 UAT/1521 Start
					spCmnCheckClientCtry('PSINDATEAFTROUT',pkgPSInPriceAfterPsOut,pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.ModuleId);
					IF pkgPSInPriceAfterPsOut <> 0 THEN
						BEGIN
							SELECT FROMPRICEDATE INTO tPSOutPriceDate
							FROM  CONSOLIDATEDTXNTBL
							WHERE TRANSACTIONNUMBER = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ReferenceNumber
							AND   TRANSACTIONTYPE = '03' AND REFTYPE = 'PS';
						EXCEPTION
							WHEN NO_DATA_FOUND THEN
								Dbg('No data found..');
                            	tPSOutPriceDate := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
							WHEN OTHERS THEN
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: Start
							--tPSOutPriceDate := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionDate;
							--tPSOutPriceDate := PKTXNDATE;
                            --While saving 03/PS, Date should be from the FromPriceDate
                            tPSOutPriceDate := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: End
						END;

						Dbg('tPSOutPriceDate '|| tPSOutPriceDate);
						
						pktxndate  			:= tPSOutPriceDate;
						--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: Starts
						IF tPSOutPriceDate < pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionTransactionDate AND tCreateSwitcin <> 0 THEN
							pktxndate  	:= pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionTransactionDate;
							Dbg('pktxndate Here Now ' || pktxndate);
						END IF;
						--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: Ends
						pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
						--pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID;
                        pkfundid  			:= ipFundId;--tAKE THE IN PARAMETERS
						--pkRuleEffectiveDate := pkgtransactionbll.pkgFDR.RuleEffectiveDate;
                        pkRuleEffectiveDate := IPRULEEFFECTIVEDATE;
						pkTransactionType   := ipTransactionType;
						
						--Tarun@HSBC UAT/322 Changes 15-Mar-2018 Start
						If NVL(tPriceOrTxnDate,'P') ='P' Then
							pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
						Elsif NVL(tPriceOrTxnDate,'P') ='T' Then
						--Tarun@HSBC UAT/322 Changes 15-Mar-2018 End
						  --pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
							pkPriceDate         := ipPriceDate;
						--Tarun@HSBC UAT/322 Changes 15-Mar-2018 Start
						--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
						ELSE
							Dbg('Inside Else 1');
						--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends						
						End If;
						--Tarun@HSBC UAT/322 Changes 15-Mar-2018 End
						
					ELSE
						--Vazeem@HSBC FCIS6.5 UAT/1521 End
						--Ashok@HSBC FCIS6.5 UAT/2556--Start
						Dbg('pkAFSSpecific' || pkAFSSpecific);
						If (pkAFSSpecific <> 0) then
							Dbg('INSIDE AFSSpecific');
							--pktxndate  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate; --Filled already
							pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
							pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID;
							pkRuleEffectiveDate := pkgtransactionbll.pkgFDR.RuleEffectiveDate;
							pkTransactionType   := ipTransactionType;	
							--Tarun@HSBC UAT/322 Changes 15-Mar-2018 Start
							If NVL(tPriceOrTxnDate,'P') ='P' Then
							  pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
							Elsif NVL(tPriceOrTxnDate,'P') ='T' Then
							--Tarun@HSBC UAT/322 Changes 15-Mar-2018 End
							  --pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;								
							  pkPriceDate         := ipPriceDate;
							--Tarun@HSBC UAT/322 Changes 15-Mar-2018 Start
							--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
							ELSE
								Dbg('Inside Else 2');
							--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends		
							End If;
							--Tarun@HSBC UAT/322 Changes 15-Mar-2018 End
              
						--Ashok@HSBC FCIS6.5 UAT/2556--End
						Else
							Dbg('ELSE of AFSSpecific');
							--CRF2829 :: FCIS 6.5.0.0.0$HSBCHK_R48 :: Ragendu R :: 8-May-2014 ::Start

							IF (pkgFUNDPRICEHOLREQ <> 0) THEN
								--pktxndate  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate; Filled already
								pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
								pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID;
								pkRuleEffectiveDate := pkgtransactionbll.pkgFDR.RuleEffectiveDate;
								pkTransactionType   := ipTransactionType;						
								--Tarun@HSBC UAT/322 Changes 15-Mar-2018 Start
								If NVL(tPriceOrTxnDate,'P') ='P' Then
									pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
								Elsif NVL(tPriceOrTxnDate,'P') ='T' Then
								--Tarun@HSBC UAT/322 Changes 15-Mar-2018 End
								 --pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;									
									pkPriceDate         := ipPriceDate;
								--Tarun@HSBC UAT/322 Changes 15-Mar-2018 Start
								--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
								ELSE
									Dbg('Inside Else 3');
								--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends		
								End If;
								--Tarun@HSBC UAT/322 Changes 15-Mar-2018 End
							ELSE															
								--CRF2829 :: FCIS 6.5.0.0.0$HSBCHK_R48 :: Ragendu R :: 8-May-2014 :: End								
								pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
								pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID;
								pkRuleEffectiveDate := pkgtransactionbll.pkgFDR.RuleEffectiveDate;
								pkTransactionType   := ipTransactionType;						
								--Tarun@HSBC UAT/322 Changes 15-Mar-2018 Start
								If NVL(tPriceOrTxnDate,'P') ='P' Then
								  pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
								Elsif NVL(tPriceOrTxnDate,'P') ='T' Then
								--Tarun@HSBC UAT/322 Changes 15-Mar-2018 End
								  --pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;						
								  pkPriceDate         := ipPriceDate;
								--Tarun@HSBC UAT/322 Changes 15-Mar-2018 Start
								--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
								ELSE
									Dbg('Inside Else 4');
								--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends
								End If;
								--Tarun@HSBC UAT/322 Changes 15-Mar-2018 End
							END IF;--CRF2829 :: FCIS 6.5.0.0.0$HSBCHK_R48 :: Ragendu R :: 8-May-2014 
						End If;						
					END IF; --Vazeem@HSBC FCIS6.5 UAT/1521
					/*
					If tValidPrice = 'N' Then
						pkgError.ErrorCode      := 'E-INVFROMPRICEDATE';
						pkgError.Description    := 'Not a valid From Price date for the Fund';
						pkgError.ErrorNumber    :=  90083;
						pkgError.ProcedureName  := 'spValidateTransaction';
						pr_log_error(g_function_id,g_Source,pkgError.Errorcode,pkgError.Description);
						--Return False;
						Raise ValidateTxnErr;
					End If;	--Vazeem@HSBC FCIS6.5 UAT/2370
					*/
					Dbg('pkRuleEffectiveDate : : : ' || pkRuleEffectiveDate);
					Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID : : : ' || pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID);
					Dbg('PKTXNDATE : : : ' || PKTXNDATE);
					If pkRuleEffectiveDate Is Null Then
						Begin
							Select MAX(RuleEffectiveDate) Into pkRuleEffectiveDate
							From FundDemographicsTbl
							--Where FundID = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID
                            --Where FundID = Decode(pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionType,'03',pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID,pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID)-- TO TAKE CARE OF sWITCH IN LEG.
							Where FundID = CASE pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionType 
												WHEN '03' THEN 
													pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID 
												ELSE 
													pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID 
											END-- TO TAKE CARE OF Switch IN LEG.
							--And Once_Auth = 'Y'
							--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
							AND ONCE_AUTH ='Y' AND RECORD_STAT ='O'
							--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: Start
							--And RuleEffectiveDate <= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionDate;
							And RuleEffectiveDate <= PKTXNDATE;
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: End
						Exception
							When Others Then
								operrorcode      := 'E-INVPRICEDATE';
								operrormsg    	 := 'Not a valid To Price date for the Fund';
								operrornumber    :=  90083;
								operrorproc  	 := 'spValidateTransaction-'||To_Char(tSubREFDate,'dd/mm/yyyy');
								--pr_log_error(g_function_id,g_Source,pkgError.Errorcode,pkgError.Description);
								--Return False;
								Return;
						End;
					End If;
					
				--Joseph@HSBCMINT/GLOBALTA-19491 Changes 22-Nov-2022 START
				--During Project Allocation of 02PS, system is using 02PS-TransactionDate to re-derive the latest-price to be used for Project allocation.
				--This goes for a toss for 02PS (which aligns itself to 03PS dates on txn save), so lets use the already derived on save FromPriceDate only instead of letting system derive again with 02PS txn-date.
				Else --IF PKGTXNADDINFO.TXNMODE IN ('2','8')
					Dbg('Inside Else here');
					Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionNumber=>'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionNumber);
					BEGIN
						SELECT FROMPRICEDATE INTO PKTXNDATE
						FROM CONSOLIDATEDTXNTBL
						WHERE TRANSACTIONNUMBER = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionNumber;
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							Dbg('No data found for this transaction');
					END;
					Dbg('PKTXNDATE@Else=>'||PKTXNDATE);					
				--Joseph@HSBCMINT/GLOBALTA-19491 Changes 22-Nov-2022 END
				End If;
				Dbg('pkRuleEffectiveDate:::::: ' || pkRuleEffectiveDate);
				DBg('tPSOutPriceDate--->>'||tPSOutPriceDate);
				
				--Tarun@HSBC UAT/322 Changes 15-Mar-2018 Start
				/*
				Code moved up  to get tPriceOrTxnDate while assigning variable pkPriceDate
				spGetPseudoSwitchLag_h_Custom(pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Fundid,pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID,tSwitchLag,tPSLAGOPTION,tCalendarBasis, tPriceOrTxnDate);
				
				Dbg('tSwitchLag--->'||tSwitchLag);
				Dbg('tPSLagOption--->'||tPSLagOption);
				Dbg('tCalendarBasis--->'||tCalendarBasis);
				*/
				
        
				--IF pkgTxnBll_custom.pkgTxnCustom.v_constxncustom.OVERRIDESWITCHINPRICEDATE = 'Y' or tPriceOrTxnDate In ('P', 'T') Then
				IF pkgTxnBll_custom.pkgTxnCustom.v_constxncustom.OVERRIDESWITCHINPRICEDATE = 'Y' or tPriceOrTxnDate In ( 'T' ) Then
				--Tarun@HSBC UAT/322 Changes 15-Mar-2018 End
					Dbg('pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate>>'||pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate);
					pktxndate  			:= pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionTransactionDate;
					pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
					pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID;
					pkRuleEffectiveDate := tSubREFDate;
					pkTransactionType   := '02';
					pkPriceDate         := pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate;
				End if;

			ELSE
				Dbg('Coming in BIG ELSE LOOP');
				--AFS Retro Hari@Blore 24/11/2005 (Prathish@AFS-LIVE5.7/644 - 21-Dec-2004 - End)
				--CRF2829 :: FCIS 6.5.0.0.0$HSBCHK_R48 :: Ragendu R :: 8-May-2014 ::Start
				IF (pkgFUNDPRICEHOLREQ<>0) THEN
					--Joseph R K @ HSBC UAT 12.3/122 on 12th April 2017 start
					--Since this procedure is called many times, during subsequent runs system corrects the pricedate even if user provides invalid frompricedate.
					--Also, for HSBC, when FUNDPRICEHOLREQ is ON, DOTNET system throws error if user changes FromPriceDate
					--PKTXNDATE  			:= PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FROMPRICEDATE;
					--Joseph R K @ HSBC UAT 12.3/122 on 12th April 2017 end
					PKMODULEID 			:= PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.MODULEID;
					PKFUNDID  			:= PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FUNDID;
					PKRULEEFFECTIVEDATE := PKGTRANSACTIONBLL.PKGFDR.RULEEFFECTIVEDATE;
					PKTRANSACTIONTYPE   := ipTransactionType;
					PKPRICEDATE         := PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FROMPRICEDATE;
				ELSE
					--CRF2829 :: FCIS 6.5.0.0.0$HSBCHK_R48 :: Ragendu R :: 8-May-2014 ::End
					pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
					pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID;
					pkRuleEffectiveDate := pkgtransactionbll.pkgFDR.RuleEffectiveDate;
					pkTransactionType   := ipTransactionType;
					pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;

					--END IF; --CRF2829 :: FCIS 6.5.0.0.0$HSBCHK_R48 :: Ragendu R :: 8-May-2014
					/*
					If tValidPrice = 'N' Then
						pkgError.ErrorCode      := 'E-INVFROMPRICEDATE';
						pkgError.Description    := 'Not a valid From Price date for the Fund';
						pkgError.ErrorNumber    :=  90083;
						pkgError.ProcedureName  := 'spValidateTransaction';
						pr_log_error(g_function_id,g_Source,pkgError.Errorcode,pkgError.Description);
						--Return False;
						Raise ValidateTxnErr;
					End If;
					*/
					--Vazeem@HSBC FCIS6.2 UAT/49 On 23-March-2006 Start
					-- Commented By Tanmay as advised By Vaz because for Pseudo Switch 02/PS leg date due to lag is derived and we are not refereing it anywhere AS DATA IS DIRECTLY PICKED FROM psdetails TABLE.
					-- And while 03/PS leg the custom package is setting up the data and sending it to the package since pkgtransactionbll is calling it twice once for in and out the out should only consider the out part.
					-- IUTR5--512
--						IF (ipTransactionType = '03' AND pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType = 'PS'
--						AND pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID IS NOT NULL And tPseudoCmnPriceDt = 0) THEN
--						--IF pkgPseudoSwitchDetailsData.COUNT > 0 THEN
--						--IF pkgPseudoSwitchDetailsData(1).SubscriptionPriceDate IS NOT NULL THEN
--						IF pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl.COUNT > 0 THEN
--							IF pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate IS NOT NULL THEN
--
--								--tValidPrice := NULL;
--								--tPriceDate  := NULL;
--
--								SELECT MAX(RuleEffectiveDate) INTO tToRuleEffectiveDate
--								FROM FundDemoGraphicsTbl
--								WHERE FundID = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID
--								--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: Start
--								--AND RuleEffectiveDate <= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionDate
--								AND RuleEffectiveDate <= pktxndate
--								--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: End
--								AND Auth_stat = 'A';
--								Dbg('validating topricedate:' || pktxndate ||'~~'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID||'~~'||tToRuleEffectiveDate||'~~'||pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate);
--								--Vazeem@HSBC FCIS6.5 UAT/1521 Start
--
--								--Jose@HSBC FCIS6.5 UAT/2171 starts
--								--IF pkOvrrideSwitchInPrice = 'Y' Then        --This field/flag is now available in consolidatedtxntbl_custom
--								--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1592 :: Salonee :: 04-Aug-2016 :: Start
--								--IF pkgTxnBll_custom.pkgTxnCustom.v_constxncustom.OVERRIDESWITCHINPRICEDATE <> 'Y' Then
--								IF NVL(pkgTxnBll_custom.pkgTxnCustom.v_constxncustom.OVERRIDESWITCHINPRICEDATE,'N') <> 'Y' Then
--								--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1592 :: Salonee :: 04-Aug-2016 :: End
--								--Jose@HSBC FCIS6.5 UAT/2171 ends
--									IF pkgPSInPriceAfterPsOut <> 0 THEN
--										--Sai Kumar@HSBC FCIS 6.5 CR-2370 Start . Deriving the Pseudo-switch IN (SI) price date based on the Pseudo-switch OUT's (SO) price date frequency and Pseudo-switch Lag maintained.
--										--tPSOutPriceDate := pkgTxn.FromPriceDate;
--
--										spGetPseudoSwitchLag_h_Custom(pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Fundid,pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID,tSwitchLag,tPSLAGOPTION,tCalendarBasis, tPriceOrTxnDate);
--
--										Dbg('tSwitchLag--->'||tSwitchLag);
--										Dbg('tPSLagOption--->'||tPSLagOption);
--										Dbg('tCalendarBasis--->'||tCalendarBasis);
--										DBG('tPriceOrTxnDate------>'||tPriceOrTxnDate);
--
--										--Vazeem@Start
--										--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1592 :: Salonee :: 04-Aug-2016 :: Start
--										--cmmenting as now we dont use "User defined lag but all dates are supported
--										/*
--										IF tPSLAGOPTION = 'U' AND tSwitchLag > 0 THEN  --User Defined lag
--											IF tCalendarBasis = 'S' then
--												tHolidayentitytype := 'S';
--												tHolidayentityid := 'SYSTEM';
--											ELSIF tCalendarBasis = 'M' then
--												tHolidayentitytype := 'M';
--												SELECT AMCID INTO tHolidayentityid
--												FROM FUNDDEMOGRAPHICSTBL
--												WHERE FUNDID = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID
--												AND  AUTH_STAT = 'A' AND LATESTRULE <> 0;
--											ELSIF tCalendarBasis = 'F' then
--												tHolidayentitytype := 'F';
--												tHolidayentityid := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID;
--											END IF;
--
--											Dbg('tSwitchLag'||tSwitchLag||'tHolidayentitytype'||tHolidayentitytype||'tHolidayentityid'||tHolidayentityid);
--											spFmgGetNextWorkDate(pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate
--													, tSwitchLag
--													, tPSOutPriceDate
--													, pkgError.ErrorCode
--													, pkgError.Description
--													, pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID
--													, tHolidayentityid
--													,tHolidayentitytype
--													);
--										ELSIF tPSLAGOPTION = 'S' THEN  --Settlement Date
--											tPSOutPriceDate := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SettlementDate;
--										Else
--											tPSOutPriceDate := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
--										End If;
--										*/
--										IF tPriceOrTxnDate = 'P' THEN
--											IF tPSLagOption = 'T' THEN
--												tPSLagDate := pkgtransactionbll.pkgtxn.V_CONSOLIDATEDTXNTBL.TRANSACTIONDATE;
--											ELSIF tPSLagOption = 'P' THEN
--												tPSLagDate := pkgtransactionbll.pkgtxn.V_CONSOLIDATEDTXNTBL.FROMPRICEDATE;
--											ELSIF tPSLagOption = 'D' THEN
--												tPSLagDate := pkgtransactionbll.pkgtxn.V_CONSOLIDATEDTXNTBL.DEALINGDATE;
--											ELSIF tPSLagOption = 'S' THEN
--												tPSLagDate := pkgtransactionbll.pkgtxn.V_CONSOLIDATEDTXNTBL.SETTLEMENTDATE;
--											END IF;
--											DBG('tPSLagDate ..' || tPSLagDate);
--											IF NVL(tPSLagOption,'N') = 'N' THEN
--												tPSOutPriceDate := pkgtransactionbll.pkgtxn.V_CONSOLIDATEDTXNTBL.FROMPRICEDATE;
--											ELSE
--												IF tCalendarBasis <> 'C' THEN
--													IF tCalendarBasis = 'S' then
--														tHolidayentitytype := 'S';
--														tHolidayentityid := 'SYSTEM';
--													ELSIF tCalendarBasis = 'M' then
--														tHolidayentitytype := 'M';
--														SELECT AMCID INTO tHolidayentityid
--														FROM FUNDDEMOGRAPHICSTBL
--														WHERE FUNDID = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID
--														AND  AUTH_STAT = 'A' AND LATESTRULE <> 0;
--													ELSIF tCalendarBasis = 'F' then
--														tHolidayentitytype := 'F';
--														tHolidayentityid := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID;
--													END IF;
--
--													Dbg('tSwitchLag'||tSwitchLag||'tHolidayentitytype'||tHolidayentitytype||'tHolidayentityid'||tHolidayentityid);
--													spFmgGetNextWorkDate(tPSLagDate
--															, tSwitchLag
--															, tPSOutPriceDate
--															, pkgError.ErrorCode
--															, pkgError.Description
--															, pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID
--															, tHolidayentityid
--															,tHolidayentitytype
--															);
--													IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
--														DBG('Error in ..1==tCalendarBasis = M=='||SQLERRM);
--														Dbg('PKGERROR.ERRORCODE is '||PKGERROR.DESCRIPTION||' and PKGERROR.DESCRIPTION '||PKGERROR.DESCRIPTION);
--														RAISE GETPRICEERR;
--													END IF;
--													--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT2 :: #42 :: Joseph R K :: 6-Aug-16 :: Start
--													--commenting below assigning
--													--DBG('tNextWorkDate..' || tNextWorkDate);
--													--tPSOutPriceDate := tNextWorkDate;
--													Dbg('tPSOutPriceDate---->'||tPSOutPriceDate);
--													--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT2 :: #42 :: Joseph R K :: 6-Aug-16 :: End
--												ELSE
--													tPSOutPriceDate := tPSLagDate + tSwitchLag;
--												END IF;
--												DBG('tPSOutPriceDate ..' || tPSOutPriceDate);
--												--There is a chance that tPSOutPriceDate falls on Holiday since we are taking the frompricedate/settlementdate
--												spFMGGetCalendarDetails(tPSOutPriceDate --ipAppDate
--																		,1 --ipNumberOfDaysPre
--																		,1 --ipNumberOfDaysNext
--																		,pkgtransactionbll.pkgtxn.V_CONSOLIDATEDTXNTBL.MODULEID --ipModuleId
--																		,tHoliday --opHoliday
--																		,tPreviousWorkDate --opPrevWorkDate
--																		,tNextWorkDate --opNextWorkDate
--																		,PKGERROR.ERRORCODE --opErrCode
--																		,PKGERROR.DESCRIPTION --opErrDescription
--																		,pkgtransactionbll.pkgtxn.V_CONSOLIDATEDTXNTBL.SUBSCRIPTIONFUNDID --ipEntityId
--																		,'F' --ipEntityType
--																		);
--
--												IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
--													DBG('Error in ..1==spFMGGetCalendarDetails =='||SQLERRM);
--													Dbg('PKGERROR.ERRORCODE is '||PKGERROR.DESCRIPTION||' and PKGERROR.DESCRIPTION '||PKGERROR.DESCRIPTION);
--													RAISE GETPRICEERR;
--												END IF;
--												IF tholiday <> 0 THEN
--													tPSOutPriceDate := tNextWorkDate;
--												END IF;
--											END IF;
--										ELSE
--											tPSOutPriceDate := pktxndate;
--										END IF;
--										DBG('tPSOutPriceDate finally in cmn price..' || tPSOutPriceDate);
--										--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1592 :: Salonee :: 04-Aug-2016 :: End
--										--Sai Kumar@HSBC FCIS 6.5 CR-2370 End . Deriving the Pseudo-switch IN (SI) price date based on the Pseudo-switch OUT's (SO) price date frequency and Pseudo-switch Lag maintained.
--									ELSE
--										--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: Start
--										--tPSOutPriceDate := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionDate;
--										tPSOutPriceDate := pktxndate;
--										--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: End
--									END IF;
--								--Jose@HSBC FCIS6.5 UAT/2171 starts
--								ELSE
--									--tPSOutPriceDate := pkgPseudoSwitchDetailsData(1).SubscriptionPriceDate;
--									--tPSOutPriceDate := pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate;
--									tPSOutPriceDate := pktxndate;
--								END IF;
--								--Jose@HSBC FCIS6.5 UAT/2171 ends
--
--								--pktxndate  			:= tPSOutPriceDate;
--								pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
--								pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID;
--								pkRuleEffectiveDate := tToRuleEffectiveDate;
--								pkTransactionType   := '02';
--								--pkPriceDate         := pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate;
--								--Vazeem@HSBC FCIS6.5 UAT/1521 End
--								--Dbg('after cmnGetPriceDates:' || tValidPrice||'~~'||tPriceDate);
--								-- FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Switch Trade Date : Ajay Raina :: 15-June-2011 start
--								/*
--								IF tSwitchCutOff = 0 THEN
--								-- FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Switch Trade Date : Ajay Raina :: 15-June-2011 END
--									If tValidPrice = 'N' Then
--										pkgError.ErrorCode      := 'E-INVSUBFNDPRICEDATE';
--										pkgError.Description    := 'Not a valid Price date for the Subscription Fund';
--										pkgError.ErrorNumber    :=  90183;
--										pkgError.ProcedureName  := 'spValidateTransaction';
--										pr_log_error(g_function_id,g_Source,pkgError.Errorcode,pkgError.Description);
--										--Return False;
--										Raise ValidateTxnErr;
--									End If;
--								-- FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Switch Trade Date : Ajay Raina :: 15-June-2011 START
--								END IF;
--								*/
--								-- FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Switch Trade Date : Ajay Raina :: 15-June-2011 end
--							END IF;
--						End If;
--					End If;
					--IUTR5---iSSUE-512-- eNDS.
					--Vazeem@HSBC FCIS6.2 UAT/49 On 23-March-2006 End

				END IF; --AFS Retro Hari@Blore 24/11/2005 (Prathish@AFS-LIVE5.7/644 - 21-Dec-2004)

			End If;
		END IF;
	END IF;

	Dbg('Rule Eff Date 2:: ' || PKRULEEFFECTIVEDATE);
	If PKRULEEFFECTIVEDATE Is Null Then
		PKRULEEFFECTIVEDATE := IPRULEEFFECTIVEDATE;
	End If;

	IF ipTransactionType = '04' THEN
        --tPriceDate := Null;
        --tValidPrice := Null;
        If pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ToPriceDate IS NOT NULL Then
            --Ragendu FCIS 6.5.0.0.0$HSBCHK_R48 CRF2829 Start
            IF (pkgFUNDPRICEHOLREQ<>0) THEN
				pktxndate  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ToPriceDate;
				pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
				pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ToFundID;
				pkRuleEffectiveDate := pkgtransactionbll.pkgFDR.RuleEffectiveDate;
				pkTransactionType   := '54';
				pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ToPriceDate;

            ELSE
            --Ragendu FCIS 6.5.0.0.0$HSBCHK_R48 CRF2829 End
				pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
				pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ToFundID;
				pkRuleEffectiveDate := pkgtransactionbll.pkgFDR.RuleEffectiveDate;
				pkTransactionType   := '54';
				pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ToPriceDate;
            END IF; --Ragendu FCIS 6.5.0.0.0$HSBCHK_R48 CRF2829
			/*
            If tValidPrice = 'N' Then
                    pkgError.ErrorCode      := 'E-INVTOPRICEDATE';
                    pkgError.Description    := 'Not a valid To Price date for the To Fund';
                    pkgError.ErrorNumber    :=  90084;
                    pkgError.ProcedureName  := 'sfValidatePriceBasis';
                    Return False;
            End If;
			*/
        End If;

		--Check whether the fund is Forward pricing fund or not.
		IF pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ToDealingDate IS NULL THEN
			BEGIN
				SELECT ForwardPricing into tForwardPricing
				FROM SpecificFundPriceDateSetUpTbl A
				WHERE A.FundID = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ToFundId
				AND A.TransactionType = ipTransactionType
				AND A.RuleEffectiveDate =
										(SELECT MAX(RuleEffectiveDate) FROM FundDemographicsTbl B
										--WHERE A.FundID = B.FundID AND B.Auth_stat = 'A' AND B.RECORD_STAT = 'O' AND B.ONCE_AUTH = 'Y'
										--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
										  WHERE A.FundID = B.FundID AND B.RECORD_STAT = 'O' AND B.ONCE_AUTH = 'Y'
										--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
										--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: Start
										--AND B.RuleEffectiveDate <= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionDate)
										AND B.RuleEffectiveDate <= pktxndate)
										--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: End
				--AND A.Auth_stat = 'A'
				;

				IF tForwardPricing <> 0 THEN

				   --CRF2829 :: FCIS 6.5.0.0.0$HSBCHK_R48 Ragendu R :: 8-May-2014 ::Start
					IF (pkgFUNDPRICEHOLREQ<>0) THEN
						pktxndate  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
						pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
						pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ToFundID;
						pkRuleEffectiveDate := pkgtransactionbll.pkgFDR.RuleEffectiveDate;
						pkTransactionType   := ipTransactionType;
						pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
					ELSE
					--CRF2829 :: FCIS 6.5.0.0.0$HSBCHK_R48 Ragendu R :: 8-May-2014 ::End
						pkmoduleid 			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ModuleID;
						pkfundid  			:= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ToFundID;
						pkRuleEffectiveDate := pkgtransactionbll.pkgFDR.RuleEffectiveDate;
						pkTransactionType   := ipTransactionType;
						pkPriceDate         := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
					END IF; --CRF2829 :: FCIS 6.5.0.0.0$HSBCHK_R48 Ragendu R :: 8-May-2014
				END IF;
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
					--pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.DealingDate  :=  pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionDate;
					Dbg('No data found for ForwardPricing when in spCmnGetPriceDates_h_custom@1');
				WHEN OTHERS THEN
					--pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.DealingDate  :=  pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionDate;
					Dbg('When others for ForwardPricing when in spCmnGetPriceDates_h_custom@1'||SQLERRM);
			END;
		END IF;
	END IF;
	--Joseph for HSBC upgrade end

	--Jaison R4 IUT1#70 - Start
	Dbg('pkRuleEffectiveDate : : : ' || pkRuleEffectiveDate);
	Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID : : : ' || pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID);
	Dbg('PKTXNDATE : : : ' || PKTXNDATE);
	If pkRuleEffectiveDate Is Null Then
		Begin
			Select MAX(RuleEffectiveDate) Into pkRuleEffectiveDate
			From FundDemographicsTbl
			Where FundID = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID
			--And Once_Auth = 'Y'
			--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
			AND ONCE_AUTH ='Y' AND RECORD_STAT ='O'
			--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: Start
			--And RuleEffectiveDate <= pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.TransactionDate;
			And RuleEffectiveDate <= PKTXNDATE;
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1040 :: Joseph R K :: 2-July-16 :: End
		Exception
			When Others Then
				operrorcode      := 'E-INVPRICEDATE';
				operrormsg    	 := 'Not a valid To Price date for the Fund';
				operrornumber    :=  90083;
				operrorproc  	 := 'spValidateTransaction-'||To_Char(tSubREFDate,'dd/mm/yyyy');
				--pr_log_error(g_function_id,g_Source,pkgError.Errorcode,pkgError.Description);
				--Return False;
				Return;
		End;
	End If;
	--Jaison R4 IUT1#70 - End

	Dbg('pkfundid-->'||pkfundid);
	Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID : : : ' || pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID);
	Dbg('pkRuleEffectiveDate-->'||pkRuleEffectiveDate);
	Dbg('pkTransactionType-->'||pkTransactionType);
	--Sanjay Ajit @ HSBCUKTA UAT 12.4/88 on 07th February 2019 Starts
	If Nvl(pkfundid, '#') <> Nvl(pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID, '#') And pkfundid Is Not Null Then
		Begin
			Select MAX(RuleEffectiveDate) Into pkRuleEffectiveDate
			From FundDemographicsTbl
			Where FundID = pkfundid
			--And Once_Auth = 'Y'
			--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
			AND ONCE_AUTH ='Y' AND RECORD_STAT ='O'
			--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
			And RuleEffectiveDate <= PKTXNDATE;
		Exception
			When Others Then
				operrorcode      := 'E-INVPRICEDATE';
				operrormsg    	 := 'Not a valid To Price date for the Fund';
				operrornumber    :=  90083;
				operrorproc  	 := 'spValidateTransaction-'||To_Char(tSubREFDate,'dd/mm/yyyy');
				Return;
		End;
	End If;
	--Sanjay Ajit @ HSBCUKTA UAT 12.4/88 on 07th February 2019 Ends

    Begin
		--In case of Pseudo switch IN, all variables (from price date) is already derived in spFmgGenPseudoSwitch_h_Custom hence no need to recalculate.
		--Tarun@HSBC UAT/368 Changes 07-Jun-2018 Start
		--If pkgTxnBll_Custom.pkgPSCalledFrom = 'NONNOTIONALPSEUDO' And ipTransactionType = '02' Then
		If pkgTxnBll_Custom.pkgPSCalledFrom = 'NONNOTIONALPSEUDO' And ipTransactionType = '02' AND NVL(ipRefType,'~') <> 'BB' Then
		--Tarun@HSBC UAT/368 Changes 07-Jun-2018 End
			Dbg('Call is from spFmgGenPseudoSwitch_h_Custom to generate switch sibscription leg.');
			OPERRORCODE     := 'I-SUCCESS';
			OPERRORMSG      := 'Activity Completed Successfully';
			OPERRORNUMBER   := 20056;
			OPERRORPROC     := 'spCmnGetPriceDates_h_custom';
			OPPRICEDATE     := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FromPriceDate;
			RETURN;
		End If;
        --Start Mohith-FCIS 5.10 Pricing Valuation Frequency Changes for handling cutoff as days before price date on 25-Aug-2004
        --SELECT CutOffDay, CutOffWeek, CutOffMonth, CutOffFrequency
        SELECT NVL(a.CutOffDay,0), NVL(a.CutOffWeek,0), NVL(a.CutOffMonth,0), NVL(a.CutOffFrequency,'~')
        --Joseph for HSBC upgrade start
	    --,HOLIDAYRULE, CALENDARBASIS,PRICEDAY
	    --AFS Retro Hari@Blore (Prathish@AFS-LIVE5.10/103 - 08-Jun-2005 - Start)
	    ,a.HolidayRule, NVL(b.CutOffCalendarBasis, a.CalendarBasis)
	    --AFS Retro Hari@Blore (Prathish@AFS-LIVE5.10/103 - 08-Jun-2005 - End)
	    --Vipul@HSBC FCIS 6.5 CR 2243 Starts
		,NVL(b.DealingCutOffDays,0)
		--Vipul@HSBC FCIS 6.5 CR 2243 Ends
		--Binoy HSBC UAT/3155
		,NVL(a.PriceDay,0)
		--Binoy HSBC UAT/3155
	    --Joseph for HSBC upgrade end
        --End   Mohith-FCIS 5.10 Pricing Valuation Frequency Changes for handling cutoff as days before price date on 25-Aug-2004
        INTO pkcutoffday, pkcutoffweek, pkcutoffmonth, pkcutofffreq
        --Start Mohith-FCIS 5.10 Pricing Valuation Frequency Changes for handling cutoff as days before price date on 25-Aug-2004
        --Joseph for HSBC upgrade start
	    --,pkholidayrule, pkcalendarbasis,pkpriceday
	    ,pkholidayrule, pkcalendarbasis
		--Vipul@HSBC FCIS 6.5 CR 2243 Starts
		,pkdealingcutoffdays
		--Vipul@HSBC FCIS 6.5 CR 2243 Ends
		--Binoy HSBC UAT/3155
		,pkpriceday
		--Binoy HSBC UAT/3155
	    --Joseph for HSBC upgrade end
		--End   Mohith-FCIS 5.10 Pricing Valuation Frequency Changes for handling cutoff as days before price date on 25-Aug-2004
		FROM SpecificFundPriceDateSetuptbl a, specificfpdatesetuptbl_custom b
		WHERE a.FundID = pkfundid
		AND a.RuleEffectiveDate = pkRuleEffectiveDate
		AND a.TransactionType = pkTransactionType
		--FCIS9.2 Changes By NItesh Chaturvedi on 03-01-2011
		-- AND AUTH_STAT = 'A'
		AND a.FundID = b.FundID
		AND a.RuleEffectiveDate = b.RuleEffectiveDate
		AND a.TransactionType = b.TransactionType;

    exception
		--Joseph added start
		when NO_DATA_FOUND then
			Dbg('No data found in SpecificFundPriceDateSetuptbl/specificfpdatesetuptbl_custom table for this fund');
            operrorcode     := 'E-NODATAFOUND';
            operrormsg      := 'NO DATA FOUND';
            operrornumber   := '20058';
            operrorproc     := 'spCmnGetPriceDates_h_custom';
            return;
		--Joseph added end
        when others then
            Dbg(substr(sqlerrm,1,100));
            operrorcode     := 'E-SQLERR';
            operrormsg      := 'error in general exception of spCmnGetPriceDates_h_custom ' || substr(sqlerrm,1,100);
            operrornumber   := '20058';
            operrorproc     := 'spCmnGetPriceDates_h_custom';
            return;
    End;

    DBG('TxnDate:' || PKTXNDATE || 'FundID:' || PKFUNDID || 'RuleEffDate:' || PKRULEEFFECTIVEDATE || 'TransactionType:' || PKTRANSACTIONTYPE);
    DBG('pkcutoffday:' || PKCUTOFFDAY || 'pkcutoffweek:' || PKCUTOFFWEEK || 'pkcutoffmonth:' || PKCUTOFFMONTH || 'pkcutofffreq:' || PKCUTOFFFREQ||'  pkpriceday  '||PKPRICEDAY);

    SELECT NEXT_DAY(TRUNC(PKTXNDATE, 'IW'),
                    DECODE(PKCUTOFFDAY,
                           '2',
                           'MONDAY',
                           '3',
                           'TUESDAY',
                           '4',
                           'WEDNESDAY',
                           '5',
                           'THURSDAY',
                           '6',
                           'FRIDAY',
                           '7',
                           'SATURDAY',
                           '1',
                           'SUNDAY'))
	INTO LV_DUMMY_DT
	FROM DUAL;

	DBG('dummy date   '||LV_DUMMY_DT);

	IF PKPRICEDAY >= PKCUTOFFDAY THEN
		PKLAGADD :=0;
	ELSE
		PKLAGADD :=1;
	END IF;

	--Joseph for HSBC upgrade start
	--The below code is from dot net
    --Vazeem@HSBC FCIS6.5 UAT/1521 Start
    --No Cutoff for Pseudo Switch In transactions.
    spCmnCheckClientCtry('PSINDATEAFTROUT',tPSInPriceAfterPsOut,ipModuleID);

    Dbg('tPSInPriceAfterPsOut:'||tPSInPriceAfterPsOut);
	--FCIS_12.4.0.0.0$HSBCUKTA :: Sprint33 :: UKTA 14954 :: SRI TATINI :: 24-Jan-2020 :: Starts
	Dbg('pkgUKHSBCSPECIFIC::'||pkgUKHSBCSPECIFIC);
	IF NVL(pkgUKHSBCSPECIFIC,'2') = 2 THEN
		spCmnCheckClientCtry('UKHSBCSPECIFIC',pkgUKHSBCSPECIFIC,pkgGlobal.ModuleId);
		DBG('pkgUKHSBCSPECIFIC>>'||pkgUKHSBCSPECIFIC);
	END IF;
    --IF tPSInPriceAfterPsOut <> 0 THEN
	--Trade cutoff required in UK to derive proper dates for PS in leg
	IF tPSInPriceAfterPsOut <> 0  and pkgUKHSBCSPECIFIC = 0 THEN
	--FCIS_12.4.0.0.0$HSBCUKTA :: Sprint33 :: UKTA 14954 :: SRI TATINI :: 24-Jan-2020 :: Ends
	--GLOBALTA-17394 :: Switch-in pricedate Fix :: Sujith M.G :: 25-Sep-2022 :: Starts
    --    IF NVL(ipRefType,'~') = 'PS' And pkTransactionType = '02' THEN
    --        pkCutoffFreq := '~';
    --    END IF;
	    IF NVL(ipRefType,'~') = 'PS' And pkTransactionType = '02' THEN
			--The New Logic is only applied for GTA Enabled Schema.
			IF  pkgGlobal.gtaEnabled <>  0  Then
				--Pick the Switch out Notice period...
				SELECT NVL(a.CutOffDay, 0)
				INTO tSWOCUTOFF
				FROM SpecificFundPriceDateSetuptbl a
				WHERE a.FundID = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID
					AND a.TransactionType = '03'
					AND a.RuleEffectiveDate = (Select max(RuleEffectiveDate)
					From funddemographicstbl
					Where Fundid = pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID
					And Once_auth ='Y' 
					And Record_stat ='O');
				--Check Switch In Cutoff is Less than SwitchOut Cutoff, then use the old Logic...
				IF pkcutoffday < tSWOCUTOFF Then
					pkCutoffFreq := '~';			
				End IF;
			Else
				pkCutoffFreq := '~';
			END IF;
		END IF;
    --GLOBALTA-17394 :: Switch-in pricedate Fix :: Sujith M.G :: 25-Sep-2022 :: Ends
    END IF;
    --Vazeem@HSBC FCIS6.5 UAT/1521 End
    --Joseph for HSBC upgrade end

    IF PKCUTOFFFREQ <> 'D' THEN

		--Tarun@HSBC UAT/522 Changes 18-Jan-2019 Start
		--IF IPWHATFOR = 'D' THEN
		IF IPWHATFOR IN ('D','EM') THEN
		--Tarun@HSBC UAT/522 Changes 18-Jan-2019 End

			DBG('Before calling spcutoff');

			SPCUTOFF;

			IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
				RAISE GETPRICEERR;
			END IF;

			IF PKCUTOFFHAPPENED THEN

				DBG('pkCutOffHappened is true'||PKTXNDATE);

				--Joseph for HSBC upgrade start
				--Vipul@HSBC FCIS 6.5 CR 2243 Starts
				If pkcutofffreq = 'Q' then

					Dbg('Inside Dtrue');
					txnMonth := to_number(to_char(pktxndate, 'MM'));
					Dbg('vatttxnMonth'||txnMonth);
					tCounter := pkcutoffmonth - Mod (txnMonth, 3);
					Dbg('vatttCounter'||tCounter);

					pkoutpricedate := pktxndate;
					For I in 1..tCounter
					Loop
						spgetpricedates(pkoutpricedate+1);
					End Loop;
					Dbg('vappkoutpricedate'||pkoutpricedate);
					--Vazeem@HSBC FCIS6.5 UAT/1779 Start
					IF to_number(to_char(pkoutpricedate,'DD')) > to_number(to_char(pktxndate, 'DD')) THEN
						spgetpricedates(pkoutpricedate+1);
					END IF;
					Dbg('vappkoutpricedate12:'||pkoutpricedate);
					--Vazeem@HSBC FCIS6.5 UAT/1779 End
					--Get the Previous Cutoff days back Date
					spFmgGetPrevWorkDate
						(pkoutpricedate
						,pkdealingcutoffdays -- no of cut off days
						, tCutOffDate --out cut off date
						, pkgerror.errorcode
						, pkgerror.description
						, pkmoduleid
						, pkfundid
						, 'F'
						);
					if pkgerror.errorcode <> 'I-SUCCESS' then
						return;
					end if;
					Dbg('tCutOffDate :'||tCutOffDate);
					Dbg('pkoutpricedate'||pkoutpricedate);
					Dbg('pktxndate'||pktxndate);
					IF pktxndate > tCutOffDate THEN
						FOR I IN 1..3 LOOP
							spgetpricedates(pkoutpricedate+1);
						END LOOP;
						Dbg('If Cutoff  Happends PriceDate  Final:'||pkoutpricedate);
					END IF;
				Else
				--Vipul@HSBC FCIS 6.5 CR 2243 Ends
				--Joseph for HSBC upgrade end

					spgetpricedates(pktxndate);

					if pkgerror.errorcode <> 'I-SUCCESS' then
						raise getpriceerr;
					end if;

				spgetpricedates(pkoutpricedate+1);
				--Vipul@HSBC FCIS 6.5 CR 2243 Starts
				End If;
				--Vipul@HSBC FCIS 6.5 CR 2243 Ends

				if pkgerror.errorcode <> 'I-SUCCESS' then
					raise getpriceerr;
				end if;

			Else


				Dbg('pkCutOffHappened is false'||pktxndate);

				--Vipul@HSBC FCIS 6.5 CR 2243 Starts
				If pkcutofffreq = 'Q' then
					Dbg('Inside Dfalse');
					txnMonth := to_number(to_char(pktxndate, 'MM'));
					Dbg('vatttxnMonth'||txnMonth);
					tCounter := pkcutoffmonth - Mod (txnMonth, 3);
					Dbg('vatttCounter'||tCounter);
					pkoutpricedate := pktxndate;
					For I in 1..tCounter
					Loop
						spgetpricedates(pkoutpricedate+1);
					End Loop;
					Dbg('vappkoutpricedate'||pkoutpricedate);
					--Vazeem@HSBC FCIS6.5 UAT/1779 Start
					IF to_number(to_char(pkoutpricedate,'DD')) > to_number(to_char(pktxndate, 'DD')) THEN
						spgetpricedates(pkoutpricedate+1);
					END IF;
					Dbg('vappkoutpricedate2:'||pkoutpricedate);
					--Vazeem@HSBC FCIS6.5 UAT/1779 End
					--Get the Previous 30days back Date
					spFmgGetPrevWorkDate
							(pkoutpricedate
							,pkdealingcutoffdays -- no of cut off days
							, tCutOffDate --out cut off date
							, pkgerror.errorcode
							, pkgerror.description
							, pkmoduleid
							, pkfundid
							, 'F'
							);
					if pkgerror.errorcode <> 'I-SUCCESS' then
						return;
					end if;
					Dbg('tCutOffDate :'||tCutOffDate);
					Dbg('pkoutpricedate'||pkoutpricedate);
					Dbg('pktxndate'||pktxndate);
					IF pktxndate > tCutOffDate THEN
						FOR I IN 1..3 LOOP
							spgetpricedates(pkoutpricedate+1);
						END LOOP;
						Dbg('If Cutoff  Happends PriceDate  Final:'||pkoutpricedate);
					END IF;
				Else
					--Vipul@HSBC FCIS 6.5 CR 2243 Ends
					spgetpricedates(pktxndate);
					--Vipul@HSBC FCIS 6.5 CR 2243 Start
				End if;
				--Vipul@HSBC FCIS 6.5 CR 2243 Ends

				if pkgerror.errorcode <> 'I-SUCCESS' then
					raise getpriceerr;
				end if;

				DBG('TxnDate is on PriceDate so again calc the FromPriceDate and after calc pkoutpricedate is 1 '||PKOUTPRICEDATE);
				DBG('pkcutoffday   '||PKCUTOFFDAY);
				DBG('Tzndate in D           '||TO_CHAR(PKTXNDATE,'D'));
				DBG('pktxndate    '||PKTXNDATE);
				DBG('pkoutpricedate   '||PKOUTPRICEDATE);

				IF NVL(PKCUTOFFFREQ, '~') <> '~' THEN
					IF PKTXNDATE = PKOUTPRICEDATE THEN
						SPGETPRICEDATES(PKOUTPRICEDATE+1);

						IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
							RAISE GETPRICEERR;
						END IF;

						DBG('TxnDate is on PriceDate so again calc the FromPriceDate and after calc pkoutpricedate is 2 '||PKOUTPRICEDATE);

					/*ELSIF PKCUTOFFFREQ = 'W' AND (TO_NUMBER(TO_CHAR(PKTXNDATE,'D')) < PKCUTOFFDAY) AND PKTXNDATE <> PKOUTPRICEDATE AND PKLAGADD = 1 THEN

					DBG('TxnDate is on PriceDate so again calc the FromPriceDate and after calc pkoutpricedate is '||PKOUTPRICEDATE);
						SPGETPRICEDATES(PKOUTPRICEDATE+1);

						IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
							RAISE GETPRICEERR;
						END IF;
						DBG('TxnDate is before CutOffDate so again calc the FromPriceDate and after calc pkoutpricedate is 3 '||PKOUTPRICEDATE);
					*/
					END IF;
				END IF;
			END IF;
		ELSIF IPWHATFOR = 'S' THEN  --Save validation
			-- for save;
			OPVALIDPRICE := 'N';

			SPCUTOFF;

			IF PKCUTOFFHAPPENED THEN
				DBG('pkCutOffHappened is true'||PKTXNDATE);

				/*IF PKCUTOFFFREQ ='W' AND PKLAGADD = 1 THEN

					PKTXNDATE := PKTXNDATE+7;
				END IF;
				SPGETPRICEDATES(PKTXNDATE);
				IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
					RAISE GETPRICEERR;
				END IF;

				IF PKTXNDATE -7 = PKOUTPRICEDATE AND PKLAGADD = 1 THEN

									SPGETPRICEDATES(PKOUTPRICEDATE+1);

									IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
										RAISE GETPRICEERR;
									END IF;
				END IF;
				*/
				--Joseph for HSBC upgrade start
				--Vipul@HSBC FCIS 6.5 CR 2243 Starts
				If pkcutofffreq = 'Q' then
					Dbg('Inside Strue');
					txnMonth := to_number(to_char(pktxndate, 'MM'));
					Dbg('vatttxnMonth'||txnMonth);
					tCounter := pkcutoffmonth - Mod (txnMonth, 3);
					if tCounter < 0 Then
						tCounter := 2;
					End If;
					Dbg('vatttCounter'||tCounter);

					pkoutpricedate := pktxndate;
					For I in 1..tCounter
					Loop
						spgetpricedates(pkoutpricedate+1);
					End Loop;
					Dbg('vappkoutpricedate'||pkoutpricedate);
					--Vazeem@HSBC FCIS6.5 UAT/1779 Start on 11-sep-2009
					IF to_number(to_char(pkoutpricedate,'DD')) > to_number(to_char(pktxndate, 'DD')) THEN

						spgetpricedates(pkoutpricedate+1);

					END IF;

					Dbg('vappkoutpricedate2:'||pkoutpricedate);
					--Vazeem@HSBC FCIS6.5 UAT/1779 End
					--Get the Previous 30days back Date
					spFmgGetPrevWorkDate
								(pkoutpricedate
								 ,pkdealingcutoffdays -- no of cut off days
								 , tCutOffDate --out cut off date
								 , pkgerror.errorcode
								 , pkgerror.description
								 , pkmoduleid
								 , pkfundid
								 , 'F'
								);
					if pkgerror.errorcode <> 'I-SUCCESS' then
						return;
					end if;
					Dbg('tCutOffDate :'||tCutOffDate);
					Dbg('pkoutpricedate'||pkoutpricedate);
					Dbg('pktxndate'||pktxndate);
					IF pktxndate > tCutOffDate THEN
						FOR I IN 1..3 LOOP
							spgetpricedates(pkoutpricedate+1);
						END LOOP;
						Dbg('If Cutoff  Happends PriceDate  Final:'||pkoutpricedate);
					END IF;
				Else
					--Vipul@HSBC FCIS 6.5 CR 2243 Ends
					spgetpricedates(pktxndate);
					--Vipul@HSBC FCIS 6.5 CR 2243 Starts
				End If;
				--Vipul@HSBC FCIS 6.5 CR 2243 Ends

				IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
					RAISE GETPRICEERR;
				END IF;

				--Joseph added on 18-July-2016 start
				If pkPriceDate = pkoutpricedate Then
					opValidPrice := 'Y';
				Else
					spgetpricedates(pkoutpricedate+1);
					if pkgerror.errorcode <> 'I-SUCCESS' then
						raise getpriceerr;
					end if;

					If pkPriceDate = pkoutpricedate Then
						opValidPrice := 'Y';
					End If;
				End If;

			Else
				Dbg('pkCutOffHappened is false'||pktxndate);
				Dbg('Came in spcmngetpricedates_h_custom for save macha');

				--Vipul@HSBC FCIS 6.5 CR 2243 Starts
				If pkcutofffreq = 'Q' then
						isdebug.writeline('Inside Sfalse');
						txnMonth := to_number(to_char(pktxndate, 'MM'));
						isdebug.writeline('vatttxnMonth'||txnMonth);
						tCounter := pkcutoffmonth - Mod (txnMonth, 3);
						isdebug.writeline('vatttCounter'||tCounter);

								pkoutpricedate := pktxndate;
								For I in 1..tCounter
								Loop
									spgetpricedates(pkoutpricedate+1);
							End Loop;
							isdebug.writeline('vappkoutpricedate'||pkoutpricedate);
							--Vazeem@HSBC FCIS6.5 UAT/1779 Start on 11-sep-2009
							IF to_number(to_char(pkoutpricedate,'DD')) > to_number(to_char(pktxndate, 'DD')) THEN
								spgetpricedates(pkoutpricedate+1);
							END IF;
							isdebug.writeline('vappkoutpricedate2:'||pkoutpricedate);
							--Vazeem@HSBC FCIS6.5 UAT/1779 End
							--Get the Previous 30days back Date
							spFmgGetPrevWorkDate
								(pkoutpricedate
								 ,pkdealingcutoffdays -- no of cut off days
								 , tCutOffDate --out cut off date
								 , pkgerror.errorcode
								 , pkgerror.description
								 , pkmoduleid
								 , pkfundid
								 , 'F'
								);
						   if pkgerror.errorcode <> 'I-SUCCESS' then
								return;
						   end if;
						   IsDebug.WriteLine('tCutOffDate :'||tCutOffDate);
						   IsDebug.WriteLine('pkoutpricedate'||pkoutpricedate);
						   IsDebug.WriteLine('pktxndate'||pktxndate);
						   IF pktxndate > tCutOffDate THEN
								FOR I IN 1..3 LOOP
									spgetpricedates(pkoutpricedate+1);
								END LOOP;
							isdebug.writeline('If Cutoff  Happends PriceDate  Final:'||pkoutpricedate);
						   END IF;
				Else
				--Vipul@HSBC FCIS 6.5 CR 2243 Ends
					spgetpricedates(pktxndate);
					Dbg('PKOUTPRICEDATE after calling spgetpricedates eeeee ' || PKOUTPRICEDATE);
				--Vipul@HSBC FCIS 6.5 CR 2243 Starts
				End If;
				--Vipul@HSBC FCIS 6.5 CR 2243 Ends
				if pkgerror.errorcode <> 'I-SUCCESS' then
					raise getpriceerr;
				end if;
				--Joseph added on 18-July-2016 end
				IF NVL(PKCUTOFFFREQ, '~') <> '~' THEN
					IF PKTXNDATE = PKOUTPRICEDATE THEN
						SPGETPRICEDATES(PKOUTPRICEDATE+1);

						IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
							RAISE GETPRICEERR;
						END IF;

						DBG('TxnDate is on PriceDate so again calc the FromPriceDate and after calc pkoutpricedate is 4 '||PKOUTPRICEDATE);

						/*ELSIF PKCUTOFFFREQ = 'W' AND (TO_NUMBER(TO_CHAR(PKTXNDATE,'D')) < PKCUTOFFDAY) AND PKTXNDATE <> PKOUTPRICEDATE AND PKLAGADD = 1 THEN

							SPGETPRICEDATES(PKOUTPRICEDATE+1);
							IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
								RAISE GETPRICEERR;
						END IF;*/
					DBG('TxnDate is before CutOffDate so again calc the FromPriceDate and after calc pkoutpricedate is 5 '||PKOUTPRICEDATE);
					END IF;
				END IF;
				IF PKPRICEDATE = PKOUTPRICEDATE THEN
					OPVALIDPRICE := 'Y';
				END IF;
			END IF;
		--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
		ELSE
			Dbg('Inside Else 5');
		--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends		
		END IF;

	ELSE
		DBG(' I AM HERE ');
		SPGETPRICEDATES(PKTXNDATE);
		DBG(' AFTER  get price dates ');
		IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
			RAISE GETPRICEERR;
		END IF;

		Dbg('PKCALENDARBASIS-->'||PKCALENDARBASIS);

		IF PKCALENDARBASIS = 'F' THEN
			TENTITYTYPE := 'F';
			TENTITYID   := PKFUNDID;
		ELSIF PKCALENDARBASIS ='S' THEN
			TENTITYTYPE := 'S';
			TENTITYID   := 'SYSTEM';
		--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
		ELSE
		Dbg('Inside Else 6');
		--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends
		END IF;

		Dbg('PKCALENDARBASIS-->'||PKCALENDARBASIS);
		Dbg('pktxndate-->'||pktxndate);
		Dbg('pkcutoffday-->'||pkcutoffday);

		IF PKCALENDARBASIS = 'C' THEN
			TCUTOFFDATE := PKTXNDATE + PKCUTOFFDAY;
		ELSE
			SPFMGGETNEXTWORKDATE
			(
			PKTXNDATE
			,PKCUTOFFDAY
			,TCUTOFFDATE
			,PKGERROR.ERRORCODE
			,PKGERROR.DESCRIPTION
			,PKMODULEID
			,TENTITYID
			,TENTITYTYPE
			);
		END IF;

		IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
			RAISE GETPRICEERR;
		END IF;

		DBG(' Mohith Says CUT Off Date is '||TCUTOFFDATE);
		DBG(' Mohith Says Price date is '||PKOUTPRICEDATE);

		IF TCUTOFFDATE > PKOUTPRICEDATE THEN
			PKCUTOFFHAPPENED := TRUE;
			DBG('Cutoff happened');
		ELSE
			PKCUTOFFHAPPENED := FALSE;
			DBG('Cutoff not happened');
		END IF;

		--Tarun@HSBC UAT/522 Changes 18-Jan-2019 Start
		--IF IPWHATFOR = 'D' THEN
		IF IPWHATFOR IN ('D','EM') THEN
		--Tarun@HSBC UAT/522 Changes 18-Jan-2019 End
			IF PKCUTOFFHAPPENED THEN
				DBG(' MOHITH SAYS INSIDE DISPLAY FOR CUTOFF TRUE');
				WHILE TCUTOFFDATE > PKOUTPRICEDATE LOOP
					SPGETPRICEDATES(PKOUTPRICEDATE + 1);
					IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
						RAISE GETPRICEERR;
					END IF;
				END LOOP;
			END IF;
		ELSIF IPWHATFOR = 'S' THEN
			DBG(' INSIDE SAVE VALIDATION');
				IF PKCUTOFFHAPPENED THEN
					DBG(' Mohith says cut off happened with price date '||PKPRICEDATE);
					OPVALIDPRICE := 'N';
					IF PKPRICEDATE = PKOUTPRICEDATE THEN
						OPVALIDPRICE := 'Y';
					ELSE
						WHILE TCUTOFFDATE > PKOUTPRICEDATE LOOP
							DBG('CUT OFF DATE INSIDE WHILE is  '||TCUTOFFDATE);
							DBG('PKOUT Price Date INSIDE WHILE is  '||PKOUTPRICEDATE);
							DBG('===============');
							SPGETPRICEDATES(PKOUTPRICEDATE + 1);
							IF PKGERROR.ERRORCODE <> 'I-SUCCESS' THEN
								RAISE GETPRICEERR;
							END IF;
							IF PKPRICEDATE = PKOUTPRICEDATE THEN
								OPVALIDPRICE := 'Y';
							END IF;
						END LOOP;

					END IF;
				ELSE
					IF PKPRICEDATE = PKOUTPRICEDATE THEN
						OPVALIDPRICE := 'Y';
					ELSE
						OPVALIDPRICE := 'N';
					END IF;
				END IF;
		--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
		ELSE
		Dbg('Inside Else 7');
		--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends
		END IF;

	END IF;

	Dbg('pkPriceDate'||pkPriceDate);
	Dbg('pkoutpricedate'||pkoutpricedate);
	Dbg('HERE BEFORE ENTER THE ADHOC ZONE-opValidPrice='||opValidPrice);
	--Sriram@HSBC UAT/281 Changes 19-Jan-2018 Starts
	--Sriram Pseudo Switch - Emergency Holiday not considered for Switch In Price Date change
	IF (NVL(opValidPrice,'~') <> 'Y' AND pkPriceDate <> pkoutpricedate and pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl.COUNT > 0) THEN
		Dbg('Before Emergency Holiday pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate--->'||pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate);
		Dbg('Before Emergency Holiday pkoutpricedate--->'||pkoutpricedate);
		Dbg('Before Emergency Holiday pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType--->'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType);
		IF pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate IS NOT NULL AND pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType = 'PS' THEN
			IF pkgemergencydayprocess.sfcheckemergencyholiday(pkoutpricedate,'F',pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID) THEN
				spFmgGetNextWorkDate(pkoutpricedate, --ipCurrentDate
											 1, --ipNumberOfDays
											 pkoutpricedate, --opNextWorkingDate
											 PKGERROR.ERRORCODE, --opErrorCode
											 PKGERROR.DESCRIPTION, --opErrorMsg
											 IPMODULEID, --ipModuleID
											 pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.SubscriptionFundID, --ipEntityId
											 'F' --ipEntityType
											 );
			END IF;
			Dbg('After Emergency Holiday pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate--->'||pkgtransactionbll.pkgTxn.v_pseudoswitchmaindtlstbl(1).SubscriptionPriceDate);
			Dbg('After Emergency Holiday pkoutpricedate--->'||pkoutpricedate);
		END IF;
		IF pkoutpricedate = pkPriceDate THEN
			opValidPrice := 'Y';
		END IF;
		Dbg('After Emergency Holiday pkoutpricedate--->'||pkoutpricedate);
		Dbg('After Emergency Holiday pkPriceDate--->'||pkPriceDate);
		Dbg('After Emergency Holiday opValidPrice--->'||opValidPrice);
	END IF;
	--Sriram@HSBC UAT/281 Changes 19-Jan-2018 Ends
	--Joseph for HSBC upgrade start
	--Narmada@HSBC FCIS 6.3 UAT/320 On 15-Nov-2006 Start
	--IF NVL(OPVALIDPRICE,'~') != 'Y' AND IPWHATFOR = 'S' THEN
	--Tarun@HSBC UAT/522 Changes 18-Jan-2019 Start
	--If NVL(opValidPrice,'~') != 'Y' and ipWhatFor in ('S','D') Then
	If NVL(opValidPrice,'~') != 'Y' and ipWhatFor in ('S','D','EM') Then
	--Tarun@HSBC UAT/522 Changes 18-Jan-2019 End
	tOutPriceDate		:= pkoutpricedate;
	Dbg('tpkoutpricedate is '||tOutPriceDate);
	--Narmada@HSBC FCIS 6.3 UAT/320 On 15-Nov-2006 End
		--Joseph for HSBC upgrade end
		DBG('Before checking for the Adhoc Price dates');
		SPCHECKFORADHOCPRICEDATES
					(

					   PKTXNDATE,
					   IPMODULEID,
					   IPFUNDID,
					   IPTRANSACTIONTYPE,

					   PKGERROR.ERRORCODE,
					   PKGERROR.DESCRIPTION,
					   PKGERROR.ERRORNUMBER,
					   PKGERROR.PROCEDURENAME,
					   PKOUTPRICEDATE,
					   OPADHOCPRICEDAY
					);
		IF PKGERROR.ERRORCODE = 'I-SUCCESS' THEN
			IF OPADHOCPRICEDAY='Y' THEN
				IF PKPRICEDATE = PKOUTPRICEDATE THEN
					OPVALIDPRICE := 'Y';
					DBG('Adhoc Price Exists '||PKOUTPRICEDATE);
				ELSE
					DBG('Adhoc Price Exists but not matching'||PKOUTPRICEDATE);
				END IF;
			END IF;
		ELSIF PKGERROR.ERRORCODE != 'E-NOTADPRICDATE' THEN
			RAISE GETPRICEERR;
		--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
		ELSE
		Dbg('Inside Else 8');
		--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends			
		END IF;
		DBG('After checking for the Adhoc Price dates');

		--Tarun@HSBC UAT/522 Changes 18-Jan-2019 Start
		--If ipWhatFor ='D'  Then
		If ipWhatFor IN ('D' ,'EM') Then
		--Tarun@HSBC UAT/522 Changes 18-Jan-2019 End
			If  pkoutpricedate Is Not Null Then
				--Adhoc price is not defaulted
				Dbg('Before calling  Adhoc ,Price date is  '||tOutPriceDate);
				Dbg('After calling Adhoc Price  is '||pkoutpricedate);

				If tOutPriceDate <  pkoutpricedate Then
					pkoutpricedate := tOutPriceDate;
				End If;
			Else
				pkoutpricedate	:= tOutPriceDate;
			End If;
		End If;

		Dbg('Price date before check fund price holiday permanent check is ' || pkoutpricedate);
		If pkgFUNDPRICEHOLREQ <> 0 Then
			Begin
				Dbg('inside Price  Holiday Check');
				If pkoutpricedate Is Null Then
					pkoutpricedate := tOutPriceDate;
				End If;

				Select Count(1) Into v_pricehdcount
				From FundPriceHolidayTbl a, FundPriceHolidayTbl_Custom b
				Where a.FundID = b.FundID
				And a.FundPriceHoliday = b.FundPriceHoliday
				And Once_Auth = 'Y'
				And Record_Stat = 'O'
				And Nvl(b.Permanent, 0) <> 0
				And a.FundID = pkFundID
				And a.FundPriceHoliday = pkoutpricedate
				;

				If v_pricehdcount > 0 Then
					Dbg('Permanent fund price maintained for this fund ' || pkFundID || ' on ' || pkoutpricedate);
					Dbg('pkoutpricedate before calling SpfmgGetFPHolidayDate_h_Custom:: ' || pkoutpricedate);
					SpfmgGetFPHolidayDate_h_Custom( pkoutpricedate
												 ,ipModuleID,ipfundid
												 ,PKGERROR.ERRORCODE
												 ,PKGERROR.DESCRIPTION
												 ,PKGERROR.ERRORNUMBER
												 ,PKGERROR.PROCEDURENAME
												 ,pkoutpricedate);
					Dbg('pkoutpricedate after calling SpfmgGetFPHolidayDate_h_Custom:: ' || pkoutpricedate);
					OPVALIDPRICE := 'Y';
				End If;
			Exception
				When NO_DATA_FOUND Then
					Dbg('Inside no data found..');
					--Null;
				When Others Then
					--Null;
					Dbg('Inside exception...'||SQLERRM);
			End;

		End If;
		Dbg('Price date after check fund price holiday permanent check is ' || pkoutpricedate);

		--Vipul@HSBC FCIS 6.5 CR 2243 Starts
		--pkoutpricedate := tOutPriceDate; --Vazeem@HSBC FCIS6.5/1687 Commented
		--Vipul@HSBC FCIS 6.5 CR 2243 Ends
		Dbg('Final out Price date  is '||pkoutpricedate);
		--Narmada@HSBC FCIS 6.3 UAT/320 On 15-Nov-2006 End
		--<FCIS_14.4.0.0.0$HSBCHK :: Sujith M G  :: <Dealing and Valuation Prices Changes> Dealing Price Check and Derivation :: 20-Oct-2021 :: Start :: Starts>--
		IF IPTRANSACTIONTYPE In ('02','03') And Nvl(utpks_utdfndpm_custom.pkg_Action_Code,'~') <> 'POPULATE' 
		Then
			Dbg('Calling spdealing_pricedate_h_custom to check Dealing Dates!.... IPRULEEFFECTIVEDATE ~'||IPRULEEFFECTIVEDATE);
			spdealing_pricedate_h_custom(IPTXNDATE       
										,IPFUNDID            
										,IPRULEEFFECTIVEDATE 
										,IPTRANSACTIONTYPE   
										,PKOUTPRICEDATE         
										,OPERRORCODE         
										,OPERRORMSG
										,OPERRORNUMBER
										,OPERRORPROC          
										,PKOUTPRICEDATE         
										,OPVALIDPRICE);   
		End If;
		Dbg('Final out Price date After spdealing_pricedate_h_custom is '||pkoutpricedate);
	   --<FCIS_14.4.0.0.0$HSBCHK :: Sujith M G  :: <Dealing and Valuation Prices Changes> Dealing Price Check and Derivation :: 20-Oct-2021 :: Start :: Ends>--
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1521 :: Thulasi/Joseph :: 28-July-16 :: Start
		/*
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1342 :: Joseph R K :: 21-July-16 :: Start
		--Lets just skip check of invalid price date during save. During Enrich this would have been done anyway.
		Dbg('pkgTxnBll_custom.g_action------>'||pkgTxnBll_custom.g_action);
		IF pkgTxnBll_custom.g_action IN ('NEW','MODIFY') THEN
			Dbg('ipTransactionType--->'||ipTransactionType);
			Dbg('pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.RefType--->'||pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.RefType);
			If ipTransactionType = '03'
			And pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.RefType = 'PS' Then
				OPVALIDPRICE := 'Y';
				pkoutpricedate := Nvl(pkoutpricedate, tOutPriceDate);
				Dbg('Pseudo Switch In :: ' || pkoutpricedate);
			End If;
		END IF;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1342 :: Joseph R K :: 21-July-16 :: End
		*/

		if pkoutpricedate is null then
		    --FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #168 :: Joseph :: 07-sep-16 :: Start
		   	IF pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.RefType = '41'	THEN
				Dbg('PKTXNDATE@last---->'||PKTXNDATE);
				SPGETPRICEDATES(PKTXNDATE);
			ELSE
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #168 :: Joseph :: 07-sep-16 :: End
				Dbg('pkPriceDate--->'||pkPriceDate);
				SPGETPRICEDATES(pkPriceDate);
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #168 :: Joseph :: 07-sep-16 :: Start
			END IF;
		    Dbg('pkoutpricedate--->'||pkoutpricedate);
			--Joseph R K @ HSBC UAT 12.3/122 on 12th April 2017 start
			--OPVALIDPRICE := 'Y';
			Dbg('IPWHATFOR--->'||IPWHATFOR);
			--Sriram@HSBC UAT/374 Changes 15-Jun-2018 Start
			--Since pkoutpricedate is derived need to be checked once again for making the valid price
			--IF NVL(IPWHATFOR,'~') <> 'S' /*AND NVL(IPREFTYPE,'~') = 'PS'*/ THEN	
			IF NVL(IPWHATFOR,'~') <> 'S' /*AND NVL(IPREFTYPE,'~') = 'PS'*/ OR pkoutpricedate = pkPriceDate THEN
			--Sriram@HSBC UAT/374 Changes 15-Jun-2018 Ends
				OPVALIDPRICE := 'Y';
			END IF;
			--Joseph R K @ HSBC UAT 12.3/122 on 12th April 2017 end
		end if;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1521 :: Thulasi/Joseph :: 28-July-16 :: End
		dbg('OPVALIDPRICE		-->'||OPVALIDPRICE);

		--Jaison - Pseudo Switch In - Start
		--Salonee commented the following as not required as in spFMGGenPseudoSwitch_h_Custom "pkgTransactionBll.pkgTxnAddInfo.CalledFrom" is passes as "S"
		/*
		If pkgTransactionBll.pkgTxnAddInfo.CalledFrom = 'P' Then
			OPVALIDPRICE := 'Y';
			pkoutpricedate := Nvl(pkoutpricedate, tOutPriceDate);
			Dbg('Pseudo Switch In :: ' || pkoutpricedate);
		End If;
		*/
		--Jaison - Pseudo Switch In - End

	End If;
	--Nagaraju N Pricing Valuation Frequency changes for FCIS 5.10 on 25-Aug-2004 end
	--Joseph for HSBC upgrade end
	
	--Sriram@HSBC UAT/353 Changes 07-MAY-2018 Starts
	--Make the Valid Price as "Yes" for BB switch
	IF (NVL(opValidPrice,'~') <> 'Y' AND pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType = 'BB') THEN
		OPVALIDPRICE := 'Y';
	END IF;
	--Sriram@HSBC UAT/353 Changes 07-MAY-2018 Ends
	
	--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-32770 / HSSIS-31454 :: Joseph R K :: 28-Nov-2023 START
	--New requirement changes done under HSSIS-32770	
	Dbg('PKTRANSACTIONTYPE=>'||PKTRANSACTIONTYPE);
	Dbg('PKFUNDID=>'||PKFUNDID);
	Dbg('B4-tXFRDATEALIGN=>'||tXFRDATEALIGN);
	IF NVL(PKTRANSACTIONTYPE,'#') = '05' THEN
		
		BEGIN
			--Get AMCID of the Fund
			tAmcID := NULL;			
			SELECT AmcID 
			INTO tAmcID
			FROM FunddemographicsTbl A
			WHERE A.FundID = PKFUNDID
			AND LatestRule <> 0
			AND Once_Auth = 'Y'
			AND FundEnabled <> 0;
		EXCEPTION 
			WHEN NO_DATA_FOUND THEN
				Dbg('No AMCID Found');				
			WHEN OTHERS THEN
				Dbg('In OTHERS AMCID ==>'||sqlerrm);
		END;
		DBG('tAmcID : '||tAmcID);
		
		pkgClientCtryAMC_Custom.spCmnCheckClientCtryAMC('XFRDATEALIGN',tAmcID,tXFRDATEALIGN);
		Dbg('tXFRDATEALIGN=>'||tXFRDATEALIGN);	
	
		IF NVL(tXFRDATEALIGN,0) <> 0 THEN
			Dbg('PKOUTPRICEDATE=>'||PKOUTPRICEDATE);
			Dbg('OPVALIDPRICE=>'||OPVALIDPRICE);
			PKOUTPRICEDATE := pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionDate;
			OPVALIDPRICE := 'Y';
		END IF;
		Dbg('PKOUTPRICEDATE@AFTER=>'||PKOUTPRICEDATE);
		Dbg('OPVALIDPRICE@AFTER=>'||OPVALIDPRICE);
	END IF;
	--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS-32770 / HSSIS-31454 :: Joseph R K :: 28-Nov-2023 END

    OPERRORCODE     := 'I-SUCCESS';
    OPERRORMSG      := 'Activity Completed Successfully';
    OPERRORNUMBER   := 20056;
    OPERRORPROC     := 'spCmnGetPriceDates_h_custom';
    OPPRICEDATE     := PKOUTPRICEDATE;

    DBG('Sucessfull from spCmnGetPriceDates_h_custom: '||PKOUTPRICEDATE);

    RETURN;

EXCEPTION

    WHEN GETPRICEERR THEN
        OPERRORCODE     := PKGERROR.ERRORCODE;
        OPERRORMSG      := PKGERROR.DESCRIPTION;
        OPERRORNUMBER   := PKGERROR.ERRORNUMBER;
        OPERRORPROC     := PKGERROR.PROCEDURENAME;
    WHEN OTHERS THEN
        DBG(SUBSTR(SQLERRM,1,100));
        OPERRORCODE     := 'E-SQLERR';
        OPERRORMSG      := 'error in general exception of spCmnGetPriceDates_h_custom ' || SUBSTR(SQLERRM,1,100);
        OPERRORNUMBER   := '20058';
        OPERRORPROC     := 'spCmnGetPriceDates_h_custom';

        RETURN;
END spCmnGetPriceDates_h_custom;
/