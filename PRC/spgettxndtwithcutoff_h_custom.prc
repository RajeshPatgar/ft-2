CREATE OR REPLACE PROCEDURE spGetTxnDtWithCutOff_h_custom(
		ipFundID               	IN  funddemographicstbl.fundid%type
		,ipTransactionType      IN  SpecificFundPriceDateSetuptbl.TransactionType%type
        ,ipTxnDate              IN  sysparamtbl.datetoday%type
        ,ipModuleID             IN  unitholdertbl.moduleid%type
        ,ipRuleEffectiveDate    IN  funddemographicstbl.RuleEffectiveDate%type
        ,ipUHId					IN  UnitHolderTbl.UnitHolderId%Type
        ,ipTxnRcdTime			IN  Date --Consolidatedtxntbl.Orderreceivedtime%type
        ,ipRefType 				IN	ConsolidatedTxnTbl.RefType%Type 			 := NULL
        ,ipOrigTxnRcdDate		IN	ConsolidatedTxnTbl.Orderreceiveddate%Type := NULL
        ,opErrorcode            out spresulttbl.errorcode%type
        ,opErrorMsg             out spresulttbl.description%type
        --IFS-ORA242 FCIS 6.5.0.10.0HSBCHK AnushaC Start
		--Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR2 SFR#35 Start
        --,opTxnDate            	in out sysparamtbl.datetoday%type --AnushaC
		,opTxnDate            	out sysparamtbl.datetoday%type
		--Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR2 SFR#35 Start
        --IFS-ORA242 FCIS 6.5.0.10.0HSBCHK AnushaC end
        -- Praveen HSBC UAT/3494 - Start
        -- Ajay Change Start
        ,ipFromfundid			IN	FUNDDEMOGRAPHICSTBL.FUNDID%TYPE			 := NULL
        ,ipFromTxnDate			IN	ConsolidatedTxnTbl.TransactionDate%TYPE  := NULL
		-- Ajay Change End
		-- Praveen HSBC UAT/3494 - End
        )
AS

/*****************************************************************************
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright © 2015  Oracle and/or its affiliates.  All rights reserved.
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
****************************************************************************
*/
/*
** Procedure Name       : spGetTxnDtWithCutOff_h_custom
** Description          : This procedure will be used to Get the Transaction Date for a Transaction when Transaction Cut-Off is Applicable.
						  FOr HSBC upgrade, this proc will be used instead of kernel one.
** Date of creation     : 11-May-2016
** Retroed-by 			: Joseph Raju Kurien
*****************************************************************************/


pkgerror                spresulttbl%rowtype;
pktxndate               sysparamtbl.datetoday%type:=iptxndate;
pkouttxndate          	sysparamtbl.datetoday%type;
pkgouttxnday          	BOOLEAN;
pkfundid                funddemographicstbl.fundid%type:=ipfundid;
pkmoduleid              unitholdertbl.moduleid%type:=ipmoduleid;
pkcutofffreq            specificfundpricedatesetuptbl.pricefrequency%type;
pkTradeCutOffMonth      INTEGER;
pkTradeCutOffWeek       INTEGER;
pkTradeCutOffDay        INTEGER;
pkRuleEffectiveDate     funddemographicstbl.RuleEffectiveDate%type:=ipRuleEffectiveDate;
pkTransactionType       SpecificFundPriceDateSetuptbl.TransactionType%type:=ipTransactionType;
pkCutOffHappened        BOOLEAN:=FALSE;
--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS - 30174 :: Ashutosh :: 31-May-2023 :: Starts
pkSegCount              INTEGER:= 0;
tSegEodCutOffApp        ClientCtryTbl.FunctionApplicable%TYPE:=0;
--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS - 30174 :: Ashutosh :: 31-May-2023 :: Ends

--Joseph added start
TYPE SpecificPriceData_RecTyp  IS RECORD
                        (
						FUNDID                    VARCHAR2(6 BYTE),
						RULEEFFECTIVEDATE         DATE,
						TRANSACTIONTYPE           VARCHAR2(2 BYTE),
						FIRSTPRICEDATE            DATE,
						PRICEFREQUENCY            VARCHAR2(1 BYTE),
						HOLIDAYRULE               VARCHAR2(1 BYTE),
						LASTPRICEDATE             DATE,
						FORWARDPRICING            NUMBER(1),
						CALENDARBASIS             VARCHAR2(1 BYTE),
						PRICEDAY                  INTEGER,
						PRICEWEEK                 INTEGER,
						PRICEMONTH                INTEGER,
						CUTOFFDAY                 INTEGER,
						CUTOFFWEEK                INTEGER,
						CUTOFFMONTH               INTEGER,
						AUTOGENERATE              NUMBER(1),
						GENERATIONTYPE            VARCHAR2(1 BYTE),
						CUTOFFFREQUENCY           VARCHAR2(1 BYTE),
						LASTWORKINGDAY            NUMBER(1),
						DEALINGLAG                NUMBER(3),
						DEALINGRULE               VARCHAR2(1 BYTE),
						PRICEDEFBASIS             VARCHAR2(1 BYTE),
						TRADECUTOFFAPPLICABLE     NUMBER(1),
						TRADECUTOFFCALENDARBASIS  VARCHAR2(1 BYTE),
						TRADECUTOFFHOLIDAYRULE    VARCHAR2(1 BYTE),
						CUTOFFCALENDARBASIS       VARCHAR2(1 BYTE),
						DEALINGCUTOFFDAYS         NUMBER(3),
						TRADECUTOFFDAY            NUMBER,
						TRADECUTOFFWEEK           NUMBER,
						TRADECUTOFFMONTH          NUMBER,
						TRADECUTOFFLASTWORKINGDAY NUMBER,
						--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: Start
						TRADECUTOFFAPPLICABLE_CUSTOM  NUMBER,
						TRADECUTOFFHOLIDAYRULE_CUSTOM VARCHAR2(1 BYTE),
						TRADECUTOFFCALENDARBASIS_CUS  VARCHAR2(1 BYTE)
						--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: End
                        );
pkgSpecificPriceData    SpecificPriceData_RecTyp;
--Joseph added end

--pkgSpecificPriceData    SpecificFundPriceDateSetUpTbl%ROWTYPE;
pkUHId					UnitHolderTbl.UnitHolderId%Type := 	ipUHId;
pkTxnRcdTime			DATE := ipTxnRcdTime;
gettxnerr             	EXCEPTION;
pktxnholidayrule        SpecificFundPriceDateSetuptbl.HOLIDAYRULE%type;
pktxncalendarbasis      SpecificFundPriceDateSetuptbl.CALENDARBASIS%type;
tCutOffdate         	Sysparamtbl.dateToday%Type;
tentitytype             Holidaytbl.entitytype%Type;
tentityid               Holidaytbl.entityid%Type;
opadhoctxndate         	sysparamtbl.datetoday%type;
opadhoctxnday          	VARCHAR2(1);
tOuttxnDate				sysparamtbl.datetoday%type;
tPSInTxnAfterPsOut    	ClientCtryTbl.FunctionApplicable%Type;
tCounter     			Number(2);
txnMonth     			Number(2);
diffindates	 			INTEGER := 0;
tTradeCutOffApp 		SpecificFundPriceDateSetuptbl.TradeCutOffApplicable%Type := 0;
pkAppDate				SysParamTbl.DateToday%Type;
tFundHoliday			FundCalendarInfoTbl.FundHoliday%Type;
tFundNextWorkDate		FundCalendarInfoTbl.FundNextWorkingDate%Type;
tFundPreviousWorkDate	FundCalendarInfoTbl.FundPrevWorkingDate%Type;
-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#65 Start
txnDateHoliday         BOOLEAN := FALSE;
-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#65 End
-- Praveen HSBC UAT/3494 - Start
-- ajay change Start
pkFromPriceFreq			SpecificFundPriceDateSetUpTbl.PRICEFREQUENCY%Type := NULL;
pkFromPriceDay			SpecificFundPriceDateSetUpTbl.PRICEDAY%Type;
pkFromCutOffHappened	BOOLEAN := FALSE;
pkFromTradeCutOffDay	specificfpdatesetuptbl_custom.TradeCutOffDay%Type;
pkFromTradeCutOffWeek	specificfpdatesetuptbl_custom.TradeCutOffWeek%Type;
pkPriceDay				SpecificFundPriceDateSetUpTbl.PriceDay%Type;
-- ajay change End
-- Praveen HSBC UAT/3494 - End

-------------- Debug----------------------------------
PROCEDURE Dbg(p_msg VARCHAR2)  IS
l_Msg     VARCHAR2(32767);
BEGIN
l_Msg := 'spGetTxnDtWithCutOff_h_custom ==> '||p_Msg;
Debug.Pr_Debug('UT' ,l_Msg);
END Dbg;
-------------------------------------------------------

FUNCTION sfactualweek(p_date    sysparamtbl.datetoday%type)
RETURN DATE
AS
	success                 EXCEPTION;
	error                   EXCEPTION;
	ttempdate               sysparamtbl.datetoday%type;
	toutdate                sysparamtbl.datetoday%type;
	tstr                    VARCHAR2(20);
	tday                    INTEGER;
BEGIN
	tstr        := TO_CHAR(p_date,'mm/yyyy');
	tstr        := '01/' || tstr;
	ttempdate   := TO_DATE(tstr, 'dd/mm/yyyy');
	tday        := TO_NUMBER(TO_CHAR(ttempdate,'D'));
	toutdate := p_date + (tday -1);
	IF TO_NUMBER(TO_CHAR(toutdate, 'MM')) <> TO_NUMBER(TO_CHAR(p_date, 'MM')) THEN
		toutdate := last_day(ttempdate);
	END IF;
	raise success;
EXCEPTION
	WHEN success THEN
		pkgerror.errorcode      := 'I-SUCCESS';
		RETURN toutdate;
	WHEN error THEN
		pkgerror.errorcode      := 'I-SUCCESS';
		RETURN NULL;
	WHEN OTHERS THEN
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of sfactualweek ' || SUBSTR(SQLERRM,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'sfactualweek';
		pkgouttxnday          	:= FALSE;
		RETURN NULL;
END sfactualweek;

------------------------------------------------------------------------------------------------------
PROCEDURE spgettxndates(p_date        sysparamtbl.datetoday%type)
AS
	tdate                       sysparamtbl.datetoday%type;
	gettxnerror               	EXCEPTION;
	--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: Start
	tSWITCHINCUTOFF             ClientCtryTbl.FunctionApplicable%TYPE:=0;
	tDEFSODATES             	ClientCtryTbl.FunctionApplicable%TYPE:=0;
	--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: End
BEGIN
	Dbg('select from specificfundpricedatestbl ,fundid,date,type: IN NEW '||pkfundid||p_date||pktransactiontype);
	Dbg('VAtdate IN NEW PROCEDURE '||tdate || ' PDATE ' || p_date);

	IF pkgSpecificPriceData.fundid IS NULL THEN
		/*
		SELECT *
		INTO pkgSpecificPriceData
		FROM SpecificFundPriceDateSetUpTbl
		WHERE FundID = pkfundid
		AND RuleEffectiveDate = pkRuleEffectiveDate
		--AND AuthType = 'A'
		AND ForwardPricing <> 0
		AND TRANSACTIONTYPE=ipTransactionType
		AND ROWNUM < 2;
		*/

		--Joseph added start
		--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: Start		
		--SELECT a.*, b.CUTOFFCALENDARBASIS, b.DEALINGCUTOFFDAYS, b.TRADECUTOFFDAY, b.TRADECUTOFFWEEK, b.TRADECUTOFFMONTH, b.TRADECUTOFFLASTWORKINGDAY		
		SELECT a.*, b.CUTOFFCALENDARBASIS, b.DEALINGCUTOFFDAYS, b.TRADECUTOFFDAY, b.TRADECUTOFFWEEK, b.TRADECUTOFFMONTH, b.TRADECUTOFFLASTWORKINGDAY,
		b.TRADECUTOFFAPPLICABLE_CUSTOM, b.TRADECUTOFFHOLIDAYRULE_CUSTOM, b.TRADECUTOFFCALENDARBASIS_CUS
		--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: End
		INTO pkgSpecificPriceData
		FROM SpecificFundPriceDateSetUpTbl a, specificfpdatesetuptbl_custom b
		WHERE a.FundID = pkfundid
		AND a.RuleEffectiveDate = pkRuleEffectiveDate
		--AND AuthType = 'A'
		AND a.ForwardPricing <> 0
		AND a.TransactionType=ipTransactionType
		AND a.FundID = b.FundID
		AND a.RuleEffectiveDate = b.RuleEffectiveDate
		AND a.TransactionType = b.TransactionType
		AND ROWNUM < 2;
		--Joseph added end

	END IF;
	
	--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: Start
	spCmnCheckClientCtry('SWITCHINCUTOFF', tSWITCHINCUTOFF, pkgGlobal.ModuleID);	
	spCmnCheckClientCtry('DEFSODATES', tDEFSODATES, pkgGlobal.ModuleID);	
	IF tSWITCHINCUTOFF =0 AND tDEFSODATES = 0 THEN
		pkgspecificpricedata.TRADECUTOFFMONTH := 0;
		pkgspecificpricedata.TRADECUTOFFWEEK := 0;
		pkgspecificpricedata.TRADECUTOFFDAY := 0;
	END IF;
	--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: End
	
	spgetforwardtxndate_h_custom(p_date
								,pkmoduleid
								,pkfundid
								,pkgspecificpricedata.PRICEFREQUENCY
								--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: Start
								--,pkgspecificpricedata.TRADECUTOFFCALENDARBASIS
								,pkgspecificpricedata.TRADECUTOFFCALENDARBASIS_CUS
								--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: End
								,pkgspecificpricedata.TRADECUTOFFMONTH
								,pkgspecificpricedata.TRADECUTOFFWEEK
								,pkgspecificpricedata.TRADECUTOFFDAY
								--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: Start
								--,pkgspecificpricedata.TRADECUTOFFHOLIDAYRULE
								,pkgspecificpricedata.TRADECUTOFFHOLIDAYRULE_CUSTOM
								--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: End
								,pkgspecificpricedata.TRADECUTOFFLASTWORKINGDAY
								,pkgerror.errorcode
								,pkgerror.description
								,pkgerror.errornumber
								,pkgerror.procedurename
								,pkouttxndate
								-- Praveen HSBC UAT/3494 - Start
								-- ajay change Start
								,pkgspecificpricedata.PRICEDAY
								,pkCutOffHappened
								,ipFromTxnDate
								,pkFromPriceFreq
								,pkFromPriceDay
								,pkFromTradeCutOffDay
								-- ajay change End
								-- Praveen HSBC UAT/3494 - End
								);

	IF pkgerror.errorcode <> 'I-SUCCESS' THEN
			raise gettxnerror;
	END IF;

	Dbg('success from spgettxndates');
	pkgerror.errorcode      := 'I-SUCCESS';
EXCEPTION
	WHEN gettxnerror THEN
		RETURN;
	WHEN NO_DATA_FOUND THEN
		Dbg('no data from spgettxndates');
		pkgerror.errorcode      := 'E-NOTFOUND';
		pkgerror.description    := 'No data found ';
		pkgerror.errornumber    := '20037';
		pkgerror.procedurename  := 'spgettxndates';
		RETURN;
	WHEN OTHERS THEN
		Dbg('when otherss of spgettxndates');
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spgettxndates';
		RETURN;
END spgettxndates;

------------------------------------------------------------------------------------------------------
PROCEDURE sptime
AS
tTransactionCutOffTime	TxnProcessingRulesTbl.TransactionCutOffTime%Type;
tcutofftime				FundIntermediaCutOffTbl_Custom.CUTOFFTIMEINMINS%TYPE;
-- Praveen HSBC UAT/3494 - Start
-- Ajay Change Start
tTxnDate 				sysparamtbl.datetoday%type;
-- Ajay Change End
-- Praveen HSBC UAT/3494 - End
BEGIN
-- Praveen HSBC UAT/3494 - Start
	-- Ajay Change Start
	/*
	The below change has been done for a special scenario when it is Weekly-Weekly or Monthly-Monthly pseudo switch and Cut-off details and Price Day is
	same for both Switch-Out and Switch-In legs. In this case CutOff happened or not is decided on basis of the Original Received date and time instead
	of Price date of Switch-Out Leg.
	*/
	IF pkTransactionType = '02' AND ipRefType = 'PS'
	AND ((pkcutofffreq = 'W' AND pkFromPriceFreq = 'W') OR (pkcutofffreq = 'M' AND pkFromPriceFreq = 'M'))
	AND pkTradeCutOffDay = pkFromTradeCutOffDay AND pkFromPriceDay = pkPriceDay THEN
		tTxnDate	:= 	ipOrigTxnRcdDate;
	ELSE
		tTxnDate	:= 	pktxndate;
	END IF;
-- Ajay change End
-- Praveen HSBC UAT/3494 - End
	Dbg('Inside sptime');
	BEGIN
		SELECT TransactionCutOffTime
		INTO tTransactionCutOffTime
		FROM TxnProcessingRulesTbl
		WHERE FundID = pkfundid
		AND RuleEffectiveDate = (SELECT Max(RuleEffectiveDate) FROM
					FundDemographicsTbl
					-- Praveen HSBC UAT/3494 - Start
					-- Ajay change Start
					--WHERE FundID = pkfundid AND RuleEffectiveDate <= pktxndate
					WHERE FundID = pkfundid AND RuleEffectiveDate <= ttxndate
					-- Ajay change End
					-- Praveen HSBC UAT/3494 - End
					--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
					--AND Auth_stat = 'A'
					AND ONCE_AUTH ='Y' AND RECORD_STAT ='O')
					--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
		--AND AuthType = 'A'
		AND TransactionType = pkTransactionType;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			pkgerror.errorcode 		:=	'E-NOTFOUND';
			pkgerror.description 	:=	'No Data Found in TxnProcessingRulesTbl';
	END;

	-- Praveen HSBC UAT/3479 - Start
	-- Cut-off maintained for more than One Intermediaries
	-- Consider the Earliest Cut-off
	--SELECT 	NVL(MAX(CUTOFFTIMEINMINS),0)
	/*
	SELECT 	NVL(MIN(CUTOFFTIMEINMINS),0)
	-- Praveen HSBC UAT/3479 - End
	INTO	tcutofftime
	FROM 	FUNDINTERMEDIARYCUTOFFTBL
	WHERE 	FUNDID = pkfundid
	AND 	TRANSACTIONTYPE = pkTransactionType
	AND 	AUTHTYPE = 'A'
	AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
	FROM	UHINTERMEDIARYTBL
	WHERE 	UnitHolderID = pkUHId
	AND		AuthRejectStatus = 'A'
	AND   	DefaultIntermediary <> 0)
	;
	*/
	--Joseph added start
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
	/*SELECT 	NVL(MIN(CUTOFFTIMEINMINS),0)
	INTO	tcutofftime
	FROM 	FundIntermediaCutOffTbl_Custom
	WHERE 	FUNDID = pkfundid
	AND 	TRANSACTIONTYPE = pkTransactionType
	AND 	Auth_stat = 'A'
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::Start
	AND 	INTERMEDIARYTYPE = 'I'
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::End
	AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
	FROM	UHINTERMEDIARYTBL
	WHERE 	UnitHolderID = pkUHId
	--AND		AuthRejectStatus = 'A'
	AND   	DefaultIntermediary <> 0)
	AND 	RECORD_STAT ='O' --FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::Start
	;*/
	spGetCutoffTime_custom(pkfundid, pkTransactionType, 'I', pkUHId, ttxndate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::Start
	IF NVL(tcutofftime,'0') = 0 THEN
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
		/*BEGIN
			SELECT 	MIN(CUTOFFTIMEINMINS)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = ipFundId
			AND 	TRANSACTIONTYPE = ipTransactionType
			AND 	Auth_stat = 'A'
			AND 	INTERMEDIARYTYPE = 'O'
			AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
			FROM	UHINTERMEDIARYTBL
			WHERE 	UnitHolderID = pkUHId
			AND   	DefaultIntermediary <> 0)
			AND 	RECORD_STAT ='O'
			;
		END;*/
		spGetCutoffTime_custom(ipFundId, ipTransactionType, 'O', pkUHId, ttxndate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	END IF;
	
	IF NVL(tcutofftime,'0') = 0 THEN
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
		/*BEGIN
			SELECT 	MIN(CUTOFFTIMEINMINS)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = ipFundId
			AND 	TRANSACTIONTYPE = ipTransactionType
			AND 	Auth_stat = 'A'
			AND 	INTERMEDIARYTYPE = 'N'
			AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
			FROM	UHINTERMEDIARYTBL
			WHERE 	UnitHolderID = pkUHId
			AND   	DefaultIntermediary <> 0)
			AND 	RECORD_STAT ='O'
			;
		END;*/
		spGetCutoffTime_custom(ipFundId, ipTransactionType, 'N', pkUHId, ttxndate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	END IF;
	
	IF NVL(tcutofftime,'0') = 0 THEN
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
		/*BEGIN
			SELECT 	MIN(CUTOFFTIMEINMINS)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = ipFundId
			AND 	TRANSACTIONTYPE = ipTransactionType
			AND 	Auth_stat = 'A'
			AND 	INTERMEDIARYTYPE = 'A'
			AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
			FROM	UHINTERMEDIARYTBL
			WHERE 	UnitHolderID = pkUHId
			AND   	DefaultIntermediary <> 0)
			AND 	RECORD_STAT ='O'
			;
		END;*/
		spGetCutoffTime_custom(ipFundId, ipTransactionType, 'A', pkUHId, ttxndate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	END IF;
	
	IF NVL(tcutofftime,'0') = 0 THEN
		BEGIN
			SELECT 	MIN(CUTOFFTIMEINMINS)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = ipFundId
			AND 	TRANSACTIONTYPE = ipTransactionType
			AND 	Auth_stat = 'A'
			AND 	INTERMEDIARYTYPE = 'G'
			AND 	RECORD_STAT ='O'
			AND 	INTERMEDIARYID IN (SELECT LegalEntity
									FROM	FundDemographicsTbl
									WHERE FundID = pkfundid 
									AND RuleEffectiveDate = (SELECT Max(RuleEffectiveDate) 
															FROM FundDemographicsTbl
															WHERE FundID = pkfundid AND RuleEffectiveDate <= ttxndate
															--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
															--AND Auth_stat = 'A'
															AND ONCE_AUTH ='Y' AND RECORD_STAT ='O'));
															--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
		END;
	END IF;
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::End
	--Joseph added end
	Dbg('CUT OFF TIME ARRIVED IS  '|| tcutofftime || '  ' || to_char(tTransactionCutOffTime, 'hh24:mi'));
	Dbg(' CASE FIRST ' ||  TO_CHAR(pktxndate,'DD/MM/YYYY') || ' ' || TO_CHAR(pkTxnRcdTime,'HH24:MI'));
	Dbg(' CASE SECOND ' || TO_CHAR(pktxndate,'DD/MM/YYYY') || ' ' || TO_CHAR(tTransactionCutOffTime + tcutofftime/1440,'HH24:MI'));

	-- Praveen HSBC UAT/3494 - Start
	-- Ajay change Start
	/*
	IF TO_DATE(TO_CHAR(pktxndate,'DD/MM/YYYY') || ' ' || TO_CHAR(pkTxnRcdTime,'HH24:MI'),'DD/MM/YYYY HH24:MI') <=
	   TO_DATE(TO_CHAR(pktxndate,'DD/MM/YYYY') || ' ' || TO_CHAR(tTransactionCutOffTime + tcutofftime/1440,'HH24:MI'),'DD/MM/YYYY HH24:MI') THEN
	*/
	IF TO_DATE(TO_CHAR(ttxndate,'DD/MM/YYYY') || ' ' || TO_CHAR(pkTxnRcdTime,'HH24:MI'),'DD/MM/YYYY HH24:MI') <=
	   TO_DATE(TO_CHAR(ttxndate,'DD/MM/YYYY') || ' ' || TO_CHAR(tTransactionCutOffTime + tcutofftime/1440,'HH24:MI'),'DD/MM/YYYY HH24:MI') THEN
	-- Ajay change End
	-- Praveen HSBC UAT/3494 - End
		Dbg (' Transaction Date is entered before cut--offtime ');
		pkCutOffHappened := FALSE;
	ELSE
		Dbg (' Transaction Date is entered After cut--offtime ');
		--Pavitra - IFS-ORA595-FCIS 6.5.0.0.0$HSBCHK_R24-CR-2676 12-11-2012 - Start
		-- Ajay@HSBC UAT/4126 Start
		-- Not Required
		--Pkgtransactionbll.SkipFutDtWarn := True;
		--Dbg('skipfutdtwarn made true');
		-- Ajay@HSBC UAT/4126 End
		--Pavitra - IFS-ORA595-FCIS 6.5.0.0.0$HSBCHK_R24-CR-2676 12-11-2012 - End
		pkCutOffHappened := TRUE;
		pktxndate := pktxndate + 1;
	END IF;
	pkgerror.errorcode      := 'I-SUCCESS';
EXCEPTION
   WHEN NO_DATA_FOUND THEN
	   pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spday';
		pkgouttxnday          	:= FALSE;
		RETURN;	
	WHEN OTHERS THEN
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spday';
		pkgouttxnday          	:= FALSE;
		RETURN;
	 
END sptime;

------------------------------------------------------------------------------------------------------
PROCEDURE spday
AS
	tday        INTEGER;
	back        EXCEPTION;
	-- Praveen HSBC UAT/3494 - Start
	-- Ajay change Start
	tTxnDate 				sysparamtbl.datetoday%type;
	-- Ajay Change End
	-- Praveen HSBC UAT/3494 - End
BEGIN
-- Praveen HSBC UAT/3494 - Start
-- ajay change Start
/*
The below change has been done for a special scenario when it is Weekly-Weekly or Monthly-Monthly pseudo switch and Cut-off details and Price Day is
same for both Switch-Out and Switch-In legs. In this case CutOff happened or not is decided on basis of the Original Received date and time instead
of Price date of Switch-Out Leg.
*/
IF pkTransactionType = '02' AND ipRefType = 'PS'
AND ((pkcutofffreq = 'W' AND pkFromPriceFreq = 'W') OR (pkcutofffreq = 'M' AND pkFromPriceFreq = 'M'))
AND pkTradeCutOffDay = pkFromTradeCutOffDay AND pkFromPriceDay = pkPriceDay THEN
	tTxnDate	:= 	ipOrigTxnRcdDate;
ELSE
	tTxnDate	:= 	pktxndate;
END IF;
-- ajay change End
-- Praveen HSBC UAT/3494 - End
	Dbg('Inside spday TO CHECK ');
	Dbg('pktxndate ' || pktxndate);
	-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#13 Start
	IF pkTradeCutOffWeek = 0 AND (pkcutofffreq = 'M' OR pkcutofffreq = 'Q' OR pkcutofffreq = 'H' OR pkcutofffreq = 'Y') THEN
	   -- Praveen HSBC UAT/3494 - Start
	   -- Ajay Change Start
	   --tday := TO_NUMBER(TO_CHAR(pktxndate, 'DD'));
	   tday := TO_NUMBER(TO_CHAR(tTxnDate, 'DD'));
	   -- Ajay Change End
	   -- Praveen HSBC UAT/3494 - End
	ELSE
		-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#13 End
		-- Praveen HSBC UAT/3494 - Start
		-- Ajay Change Start
		--tday := TO_NUMBER(TO_CHAR(pktxndate, 'D'));
		tday := TO_NUMBER(TO_CHAR(tTxnDate, 'D'));
		-- Ajay Change End
		-- Praveen HSBC UAT/3494 - End
	END IF; -- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#13
	Dbg('TDAY ' || tday || ' pkTradeCutOffDay ' || pkTradeCutOffDay);
	IF pkTradeCutOffDay < tday THEN
		pkCutOffHappened := TRUE;
	ELSIF pkTradeCutOffDay > tday THEN
		pkCutOffHappened := FALSE;
	-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#57 Start
	--ELSIF pkTxnDate = pkAppDate THEN
	ELSE
		sptime;
	END IF;
	-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#57 End
	pkgerror.errorcode      := 'I-SUCCESS';
EXCEPTION
	WHEN back THEN
		pkgerror.errorcode      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spday';
		pkgouttxnday          	:= FALSE;
		RETURN;
END spday;

-------------------------------------------------------------------------------------------------------

PROCEDURE spweek(p_week         INTEGER)
AS
	back        EXCEPTION;
BEGIN
	Dbg('Inside spweek');
	Dbg('p_week , pkTradeCutOffWeek:' || p_week || pkTradeCutOffWeek);
	--not reached cutoff
	-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#13 Start
	IF pkTradeCutOffWeek = 0 THEN
	   spday;
	ELSE
	-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#13 End
	IF p_week < pkTradeCutOffWeek THEN
		pkCutOffHappened := FALSE;
	END IF;

	IF p_week > pkTradeCutOffWeek THEN
		pkCutOffHappened := TRUE;
	END IF;

	IF p_week = pkTradeCutOffWeek THEN
		spday;
	END IF;
  END IF; -- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#13
	pkgerror.errorcode      := 'I-SUCCESS';
EXCEPTION
	WHEN back THEN
		pkgerror.errorcode      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spweek';
		pkgouttxnday          	:= FALSE;
		RETURN;
END spweek;

-------------------------------------------------------------------------------------------------------

PROCEDURE spmonth(p_month           INTEGER)
AS
	back        EXCEPTION;
	tweek       INTEGER;
BEGIN
	--not reached cutoff
	Dbg('______p_month___' || p_month);
	Dbg('______pktxncutoffmonth___' || pkTradeCutOffMonth);

	IF p_month < pkTradeCutOffMonth THEN
		pkCutOffHappened := FALSE;
	END IF;

	IF p_month > pkTradeCutOffMonth THEN
		pkCutOffHappened := TRUE;
	END IF;

	IF p_month = pkTradeCutOffMonth THEN
		tweek := TO_NUMBER(TO_CHAR(sfactualweek(pktxndate), 'W'));
		Dbg('______tweek___' || tweek);
		spweek(tweek);
	END IF;
	pkgerror.errorcode      := 'I-SUCCESS';
EXCEPTION
	WHEN back THEN
		pkgerror.errorcode      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spmonth';
		pkgouttxnday          	:= FALSE;
		RETURN;
END spmonth;

------------------------------------------------------------------------------------------------------
-- Praveen HSBC UAT/3494 - Start
-- Ajay Change Start
/*
The below procedures - sptime_fromFund, spday_fromFund, spweek_fromFund, spcutoff_fromFund are used to determine whether the Cut-Off happened or not for
the Switch-In leg in case of Pseudo Switch between two Weekly-Weekly or Monthly-Monthly funds having same Transaction Cut Off Day and Price Day
*/
PROCEDURE sptime_fromFund
AS
	tTransactionCutOffTime	TxnProcessingRulesTbl.TransactionCutOffTime%Type;
	tcutofftime				FundIntermediaCutOffTbl_Custom.CUTOFFTIMEINMINS%TYPE;
	tTxnDate 				sysparamtbl.datetoday%type;
BEGIN
	tTxnDate	:= 	ipOrigTxnRcdDate;
	Dbg('Inside sptime');
	BEGIN
		SELECT TransactionCutOffTime
		INTO tTransactionCutOffTime
		FROM TxnProcessingRulesTbl
		WHERE FundID = ipFromfundid
		AND RuleEffectiveDate = (SELECT Max(RuleEffectiveDate) FROM
								FundDemographicsTbl
								WHERE FundID = ipFromfundid AND RuleEffectiveDate <= ttxndate
								--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
								--AND Auth_stat = 'A'
								AND ONCE_AUTH ='Y' AND RECORD_STAT ='O')
								--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
		--AND AuthType = 'A'
		AND TransactionType = '03'
		;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			pkgerror.errorcode 		:=	'E-NOTFOUND';
			pkgerror.description 	:=	'No Data Found in TxnProcessingRulesTbl';
	END;

	/*
	SELECT 	NVL(MAX(CUTOFFTIMEINMINS),0)
	INTO	tcutofftime
	FROM 	FUNDINTERMEDIARYCUTOFFTBL
	WHERE 	FUNDID = ipFromfundid
	AND 	TRANSACTIONTYPE = '03'
	AND 	AUTHTYPE = 'A'
	AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
	FROM	UHINTERMEDIARYTBL
	WHERE 	UnitHolderID = pkUHId
	AND		AuthRejectStatus = 'A'
	AND   	DefaultIntermediary <> 0)
	;
	*/
	--Joseph added start
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
	/*SELECT 	NVL(MAX(CUTOFFTIMEINMINS),0)
	INTO	tcutofftime
	FROM 	FundIntermediaCutOffTbl_Custom
	WHERE 	FUNDID = ipFromfundid
	AND 	TRANSACTIONTYPE = '03'
	AND 	Auth_stat = 'A'
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::Start
	AND 	INTERMEDIARYTYPE = 'I'
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::End
	AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
	FROM	UHINTERMEDIARYTBL
	WHERE 	UnitHolderID = pkUHId
	--AND		AuthRejectStatus = 'A'
	AND   	DefaultIntermediary <> 0)
	AND 	RECORD_STAT ='O' --FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::Start
	;*/
	spGetCutoffTime_custom(ipFromfundid, '03', 'I', pkUHId, ttxndate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	--Joseph added end
	
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::Start
	IF NVL(tcutofftime,'0') = 0 THEN
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
		/*BEGIN
			SELECT 	MIN(CUTOFFTIMEINMINS)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = ipFromfundid
			AND 	TRANSACTIONTYPE = ipTransactionType
			AND 	Auth_stat = 'A'
			AND 	INTERMEDIARYTYPE = 'O'
			AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
			FROM	UHINTERMEDIARYTBL
			WHERE 	UnitHolderID = pkUHId
			AND   	DefaultIntermediary <> 0)
			AND 	RECORD_STAT ='O'
			;
		END;*/
		spGetCutoffTime_custom(ipFromfundid, ipTransactionType, 'O', pkUHId, ttxndate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	END IF;
	
	IF NVL(tcutofftime,'0') = 0 THEN
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
		/*BEGIN
			SELECT 	MIN(CUTOFFTIMEINMINS)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = ipFromfundid
			AND 	TRANSACTIONTYPE = ipTransactionType
			AND 	Auth_stat = 'A'
			AND 	INTERMEDIARYTYPE = 'N'
			AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
			FROM	UHINTERMEDIARYTBL
			WHERE 	UnitHolderID = pkUHId
			AND   	DefaultIntermediary <> 0)
			AND 	RECORD_STAT ='O'
			;
		END;*/
		spGetCutoffTime_custom(ipFromfundid, ipTransactionType, 'N', pkUHId, ttxndate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	END IF;
	
	IF NVL(tcutofftime,'0') = 0 THEN
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
		/*BEGIN
			SELECT 	MIN(CUTOFFTIMEINMINS)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = ipFromfundid
			AND 	TRANSACTIONTYPE = ipTransactionType
			AND 	Auth_stat = 'A'
			AND 	INTERMEDIARYTYPE = 'A'
			AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
			FROM	UHINTERMEDIARYTBL
			WHERE 	UnitHolderID = pkUHId
			AND   	DefaultIntermediary <> 0)
			AND 	RECORD_STAT ='O'
			;
		END;*/	
		spGetCutoffTime_custom(ipFromfundid, ipTransactionType, 'A', pkUHId, ttxndate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	END IF;
	
	IF NVL(tcutofftime,'0') = 0 THEN
		BEGIN
			SELECT 	MIN(CUTOFFTIMEINMINS)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = ipFromfundid
			AND 	TRANSACTIONTYPE = ipTransactionType
			AND 	AUTH_STAT = 'A'
			AND 	INTERMEDIARYTYPE = 'G'
			AND 	RECORD_STAT ='O'
			AND 	INTERMEDIARYID IN (SELECT LegalEntity
									FROM	FundDemographicsTbl
									WHERE FundID = pkfundid 
									AND RuleEffectiveDate = (SELECT Max(RuleEffectiveDate) 
															FROM FundDemographicsTbl
															WHERE FundID = pkfundid AND RuleEffectiveDate <= ttxndate
															--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
															--AND Auth_stat = 'A'
															AND ONCE_AUTH ='Y' AND RECORD_STAT ='O'));
															--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
		END;
	END IF;
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::End

	IF TO_DATE(TO_CHAR(ttxndate,'DD/MM/YYYY') || ' ' || TO_CHAR(pkTxnRcdTime,'HH24:MI'),'DD/MM/YYYY HH24:MI') <=
	   TO_DATE(TO_CHAR(ttxndate,'DD/MM/YYYY') || ' ' || TO_CHAR(tTransactionCutOffTime + tcutofftime/1440,'HH24:MI'),'DD/MM/YYYY HH24:MI') THEN
		Dbg (' Transaction Date is entered before cut--offtime ');
		pkFromCutOffHappened := FALSE;
	ELSE
		Dbg (' Transaction Date is entered After cut--offtime ');
		--Pavitra - IFS-ORA595-FCIS 6.5.0.0.0$HSBCHK_R24-CR-2676 12-11-2012 - Start
		-- Ajay@HSBC UAT/4126 Start
		-- Not Required
		--Pkgtransactionbll.SkipFutDtWarn := True;
		--Dbg('skipfutdtwarn made true');
		-- Ajay@HSBC UAT/4126 End
		--Pavitra - IFS-ORA595-FCIS 6.5.0.0.0$HSBCHK_R24-CR-2676 12-11-2012 - End
		pkFromCutOffHappened := TRUE;
	END IF;
	pkgerror.errorcode      := 'I-SUCCESS';
EXCEPTION
    WHEN NO_DATA_FOUND THEN
	    pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom_fromFund ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spday';
		pkgouttxnday          	:= FALSE;
		RETURN;	
		
	WHEN OTHERS THEN
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom_fromFund ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spday';
		pkgouttxnday          	:= FALSE;
		RETURN;
	 
END sptime_fromFund;

------------------------------------------------------------------------------------------------------
PROCEDURE spday_fromFund
AS
	tday        INTEGER;
	back        EXCEPTION;
	tTxnDate 				sysparamtbl.datetoday%type;
BEGIN
	tTxnDate	:= 	ipOrigTxnRcdDate;
	Dbg('Inside spday TO CHECK ');

	IF pkFromTradeCutOffWeek = 0 AND pkFromPriceFreq = 'M' THEN
	   tday := TO_NUMBER(TO_CHAR(tTxnDate, 'DD'));
	ELSE
		tday := TO_NUMBER(TO_CHAR(tTxnDate, 'D'));
	END IF;
	Dbg('TDAY ' || tday || ' pkTradeCutOffDay ' || pkFromTradeCutOffDay);
	IF pkFromTradeCutOffDay < tday THEN
		pkFromCutOffHappened := TRUE;
	ELSIF pkFromTradeCutOffDay > tday THEN
		pkFromCutOffHappened := FALSE;
	ELSE
		sptime_fromFund;
	END IF;
	pkgerror.errorcode      := 'I-SUCCESS';
EXCEPTION
	WHEN back THEN
		pkgerror.errorcode      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom_fromFund ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spday';
		pkgouttxnday          	:= FALSE;
		RETURN;
END spday_fromFund;
-------------------------------------------------------------------------------------------------------

PROCEDURE spweek_fromFund(p_week         INTEGER)
AS
	back        EXCEPTION;
BEGIN
	IF pkFromTradeCutOffWeek = 0 THEN
	   spday_fromFund;
	ELSE
	IF p_week < pkFromTradeCutOffWeek THEN
		pkFromCutOffHappened := FALSE;
	END IF;

	IF p_week > pkFromTradeCutOffWeek THEN
		pkFromCutOffHappened := TRUE;
	END IF;

	IF p_week = pkFromTradeCutOffWeek THEN
		spday_fromFund;
	END IF;
  END IF;
	pkgerror.errorcode      := 'I-SUCCESS';
EXCEPTION
	WHEN back THEN
		pkgerror.errorcode      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom_fromFund ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spweek';
		pkgouttxnday          	:= FALSE;
		RETURN;
END spweek_fromFund;

    --------------------------------------------------------------------------------------------------------------------
PROCEDURE spcutoff_fromFund
AS
	tquarter            INTEGER;
	tmonth              INTEGER;
	tweek               INTEGER;
	tday                INTEGER;
	back                EXCEPTION;
BEGIN
	IF NVL(pkFromPriceFreq, '~') = '~' THEN
		pkFromCutOffHappened := FALSE;
	END IF;
	IF pkFromPriceFreq = 'W' THEN
		spday_fromFund;
	END IF;

	IF pkFromPriceFreq = 'M' THEN
		tweek := TO_NUMBER(TO_CHAR(sfactualweek(ipOrigTxnRcdDate), 'W'));
		spweek_fromFund(tweek);
	END IF;

EXCEPTION
	WHEN back THEN
		pkgerror.errorcode      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom_fromFund ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spcutoff';
		pkgouttxnday          	:= FALSE;
		RETURN;
END spcutoff_fromFund;
-- Ajay Change End

    ---------------------------------------------------------------------------------------------------------------------
-- Praveen HSBC UAT/3494 - End
PROCEDURE spcutoff
AS
	tquarter            INTEGER;
	tmonth              INTEGER;
	tweek               INTEGER;
	tday                INTEGER;
	back                EXCEPTION;
BEGIN
	IF NVL(pkcutofffreq, '~') = '~' THEN
		pkCutOffHappened := FALSE;
	END IF;--pkcutofffreq
	Dbg('pkcutofffreq: in spcutoff is '||pkcutofffreq);
	IF pkcutofffreq = 'W' THEN
		spday;
	END IF;--pkpricefreq = 'W'

	IF pkcutofffreq = 'F' THEN
		tweek := TO_NUMBER(TO_CHAR(sfactualweek(pktxndate), 'W'));
		IF tweek IN (3,4) THEN
			tweek := tweek -2;
		END IF;--if tweek in (3,4)
		spweek(tweek);
	END IF;--pkpricefreq = 'F'

	IF pkcutofffreq = 'M' THEN
	-- Praveen HSBC UAT/3494 - Start
	-- Ajay Change Start
	IF pkFromPriceFreq = 'M' AND pkTransactionType = '02' AND ipRefType = 'PS' AND pkTradeCutOffDay = pkFromTradeCutOffDay AND pkFromPriceDay = pkPriceDay THEN
		tweek := TO_NUMBER(TO_CHAR(sfactualweek(ipOrigTxnRcdDate), 'W'));
	ELSE
	-- Ajay Change End
	-- Praveen HSBC UAT/3494 - End
				tweek := TO_NUMBER(TO_CHAR(sfactualweek(pktxndate), 'W'));
			END IF; -- Praveen HSBC UAT/3494
		spweek(tweek);
	END IF;--pkpricefreq = 'M'

	IF pkcutofffreq = 'Q' THEN
		tmonth := TO_NUMBER(TO_CHAR(pktxndate, 'MM'));
		Dbg('tmonth:'||tmonth);
		tquarter := TO_NUMBER(TO_CHAR(pktxndate, 'Q'));
		Dbg('tquarter:'||tquarter);
		tmonth := tmonth - ((tquarter-1)*3);
		Dbg('tmonthFINAL:'||tquarter);
		spmonth(tmonth);
	END IF;--pkpricefreq = 'Q'

	IF pkcutofffreq = 'H' THEN
		tmonth := TO_NUMBER(TO_CHAR(pktxndate, 'MM'));
		IF tmonth > 6 THEN
			tmonth := tmonth - 6;
		END IF;
		spmonth(tmonth);
	END IF;--pkpricefreq = 'H'

	IF pkcutofffreq = 'Y' THEN
		tmonth := TO_NUMBER(TO_CHAR(pktxndate, 'MM'));
		spmonth(tmonth);
	END IF;--pkpricefreq = 'Y'

	IF pkcutofffreq = 'U' THEN
		sptime();
	END IF;--pkpricefreq = 'Y'

	pkgerror.errorcode      := 'I-SUCCESS';
	Dbg('Successfull from spcutoff:' );
EXCEPTION
	WHEN back THEN
		pkgerror.errorcode      := 'I-SUCCESS';
		RETURN;
	WHEN OTHERS THEN
		pkgerror.errorcode      := 'E-SQLERR';
		pkgerror.description    := 'error in general exception of spGetTxnDtWithCutOff_h_custom ' || substr(sqlerrm,1,100);
		pkgerror.errornumber    := '20058';
		pkgerror.procedurename  := 'spcutoff';
		pkgouttxnday          	:= FALSE;
		RETURN;
END spcutoff;
-------------------------------------------------------------------------------------------------------
PROCEDURE spGetTxnDateWithTxnCutOfNotApp
(
ipAppDate			IN	Date
,opErrorCode		OUT	spResultTbl.ErrorCode%Type
,opErrorDesc		OUT	spResultTbl.Description%Type
,opTransactionDate  OUT	Date
)
IS
CURSOR C_TxnProcessingRules IS
SELECT TransactionCutOffTime FROM
TxnProcessingRulesTbl
WHERE FundID = pkfundid
AND RuleEffectiveDate = (SELECT Max(RuleEffectiveDate) FROM
			FundDemographicsTbl
			WHERE FundID = pkfundid AND RuleEffectiveDate <= ipAppDate
			--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
			--AND Auth_stat = 'A'
			AND ONCE_AUTH ='Y' AND RECORD_STAT ='O')
			--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
--AND AuthType = 'A'
AND TransactionType = pkTransactionType;

tFundHoliday			FundCalendarInfoTbl.FundHoliday%Type;
tFundNextWorkDate		FundCalendarInfoTbl.FundNextWorkingDate%Type;
tFundTxnSignOff			FundCalendarInfoTbl.FundTxnSignOff%Type;
tTransactionCutOffTime	TxnProcessingRulesTbl.TransactionCutOffTime%Type;
tFundPreviousWorkDate	FundCalendarInfoTbl.FundPrevWorkingDate%Type;
tAfsFunctionality   	INTEGER := 0;
vDistLevelFound 		BOOLEAN;
vInstalltype			ModuleProfilesyn.Installtype%Type;
vAgentCode				ModuleProfilesyn.AgentCode%Type;

CURSOR c_ModuleProfilesyn IS
  	SELECT Installtype,AgentCode
  	FROM ModuleProfilesyn
  	WHERE ModuleId = pkmoduleid;

tcutofftime		NUMBER := 0;
tstrSQL       	VARCHAR2(1000) := '';
tIntermedList	VARCHAR2(100);
tSwitchInCutOff CLIENTCTRYTBL.FUNCTIONAPPLICABLE%TYPE:=0;
--FCIS_12.4.0.0.0$HSBCHK_R11 CODEMERGE - ARKADEEP CHANGES FOR ::CODEMERGE ISSUE 268::16-JAN-2020::STARTS
PkgUKHSBCSPECIFIC			CLIENTCTRYTBL.FUNCTIONCODE%TYPE :=2;
--FCIS_12.4.0.0.0$HSBCHK_R11 CODEMERGE - ARKADEEP CHANGES FOR ::CODEMERGE ISSUE 268::16-JAN-2020::ENDS

BEGIN
-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#57 Start
  --IF pktxndate = ipAppdate THEN
  Dbg(' ipOrigTxnRcdDate ' || ipOrigTxnRcdDate || ' ' || pkTxnDate);
  IF pkTransactionType = '02' AND ipRefType = 'PS' AND pkTxnDate <> ipOrigTxnRcdDate THEN
      opTransactionDate := pktxndate;
  ELSE
	-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#57 End
	opTransactionDate := pktxndate;
	spCmnCheckClientCtry('AFSSPECIFIC',tAfsFunctionality, pkmoduleid);
	vDistLevelFound := FALSE;
	IF tAfsFunctionality <> 0 THEN
		IF c_ModuleProfilesyn%ISOPEN	THEN
			CLOSE c_ModuleProfilesyn;
		END IF;
		vInstalltype := NULL;
		vAgentCode   := NULL;

	    OPEN c_ModuleProfilesyn;
	    FETCH c_ModuleProfilesyn INTO vInstalltype,vAgentCode;
	    IF c_ModuleProfilesyn%NotFound THEN
		   CLOSE c_ModuleProfilesyn;
		   opErrorCode :=	'E-NOTFOUND';
		   opErrorDesc :=	sfgeterrormessage(opErrorCode, 'No Data Found in ModuleProfilesyn', null);
		   RETURN;
	    ELSE
		   CLOSE c_ModuleProfilesyn;
	    END IF;

		IF vInstalltype = 'D' THEN
			BEGIN
			   /*
			   SELECT TransactionCutOfftime INTO tTransactionCutOffTime
			   FROM UnitPriceRoundingrulestbl a
			   WHERE a.FundId    = pkfundid
			   AND a.AgentCode = vAgentCode
			   AND transactiontype = pkTransactionType
			   AND a.Effectivedate = (SELECT Max(EffectiveDate)
									  FROM UnitPriceRoundingrulestbl b
									  WHERE b.FundId = pkfundid
									   AND b.AgentCode = vAgentCode
									   AND transactiontype = pkTransactionType
									   AND b.Effectivedate <= ipAppDate
									   AND b.Authtype = 'A')
				AND a.Authtype = 'A';
				*/
				Select TransactionCutOfftime Into tTransactionCutOffTime
				From unitpricroundingrultbl_custom a, Unitpriceroundingrulestbl b
				Where a.FundId    = pkfundid
				And a.AgentCode = vAgentCode
				and a.transactiontype = pkTransactionType
				And a.Effectivedate = (Select Max(EffectiveDate)
										From Unitpriceroundingrulestbl c
										Where c.FundId = pkfundid
										And c.AgentCode = vAgentCode
										and c.transactiontype = pkTransactionType
										--Sudhakar@AFS-UAT5.7/665 on 07-Jan-2005 End
										And c.Effectivedate <= ipAppDate
										And c.Auth_stat = 'A')
				And a.AGENTCODE = b.AGENTCODE
				And a.FUNDID = b.FUNDID
				And a.EFFECTIVEDATE = b.EFFECTIVEDATE
				And a.TRANSACTIONTYPE = b.TRANSACTIONTYPE
				And b.Auth_stat = 'A';

				vDistLevelFound := TRUE;
			EXCEPTION
			  WHEN NO_DATA_FOUND THEN
				   vDistLevelFound := FALSE;
			END;
		END IF;
	END IF;

	IF (vDistLevelFound = FALSE OR tTransactionCutOffTime IS NULL) THEN
		IF C_TxnProcessingRules%ISOPEN THEN
			Close C_TxnProcessingRules;
		END IF;

		OPEN C_TxnProcessingRules;
		FETCH C_TxnProcessingRules INTO tTransactionCutOffTime;
		IF C_TxnProcessingRules%NOTFOUND THEN
			opErrorCode :=	'E-NOTFOUND';
			opErrorDesc :=	sfgeterrormessage(opErrorCode, 'No Data Found in TxnProcessingRulesTbl', null);
			RETURN;
		END IF;

		CLOSE C_TxnProcessingRules;
	END IF;

	/*
	SELECT 	NVL(MIN(CUTOFFTIMEINMINS),0)
	INTO	tcutofftime
	FROM 	FUNDINTERMEDIARYCUTOFFTBL
	WHERE 	FUNDID = pkfundid
	AND 	TRANSACTIONTYPE = pkTransactionType
	AND 	AUTHTYPE = 'A'
	AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
	FROM	UHINTERMEDIARYTBL
	WHERE 	UnitHolderID = pkUHId
	AND		AuthRejectStatus = 'A'
	AND   	DefaultIntermediary <> 0)
	;
	*/
	--Joseph added start
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
	/*SELECT 	NVL(MAX(CUTOFFTIMEINMINS),0)
	INTO	tcutofftime
	FROM 	FundIntermediaCutOffTbl_Custom
	WHERE 	FUNDID = pkfundid
	AND 	TRANSACTIONTYPE = pkTransactionType
	AND 	Auth_stat = 'A'
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::Start
	AND 	INTERMEDIARYTYPE = 'I'
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::End
	AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
	FROM	UHINTERMEDIARYTBL
	WHERE 	UnitHolderID = pkUHId
	--AND		AuthRejectStatus = 'A'
	AND   	DefaultIntermediary <> 0)
	AND 	RECORD_STAT ='O' --FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::Start
	;*/
	--Joseph added end
	spGetCutoffTime_custom(pkfundid, pkTransactionType, 'I', pkUHId, ipAppDate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::Start
	IF NVL(tcutofftime,'0') = 0 THEN
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
		/*BEGIN
			SELECT 	NVL(MIN(CUTOFFTIMEINMINS),0)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = pkfundid
			AND 	TRANSACTIONTYPE = pkTransactionType
			AND 	Auth_stat = 'A'
			AND 	INTERMEDIARYTYPE = 'O'
			AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
			FROM	UHINTERMEDIARYTBL
			WHERE 	UnitHolderID = pkUHId
			AND   	DefaultIntermediary <> 0)
			AND 	RECORD_STAT ='O' 
			;
		END;*/
		spGetCutoffTime_custom(pkfundid, pkTransactionType, 'O', pkUHId, ipAppDate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	END IF;
	
	IF NVL(tcutofftime,'0') = 0 THEN
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
		/*BEGIN
			SELECT 	NVL(MIN(CUTOFFTIMEINMINS),0)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = pkfundid
			AND 	TRANSACTIONTYPE = pkTransactionType
			AND 	Auth_stat = 'A'
			AND 	INTERMEDIARYTYPE = 'N'
			AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
			FROM	UHINTERMEDIARYTBL
			WHERE 	UnitHolderID = pkUHId
			AND   	DefaultIntermediary <> 0)
			AND 	RECORD_STAT ='O' 
			;
		END;*/
		spGetCutoffTime_custom(pkfundid, pkTransactionType, 'N', pkUHId, ipAppDate,tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	END IF;
	
	IF NVL(tcutofftime,'0') = 0 THEN
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Starts
		/*BEGIN
			SELECT 	NVL(MIN(CUTOFFTIMEINMINS),0)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = pkfundid
			AND 	TRANSACTIONTYPE = pkTransactionType
			AND 	Auth_stat = 'A'
			AND 	INTERMEDIARYTYPE = 'A'
			AND 	INTERMEDIARYID IN (SELECT DISTINCT ENTITYID
			FROM	UHINTERMEDIARYTBL
			WHERE 	UnitHolderID = pkUHId
			AND   	DefaultIntermediary <> 0)
			AND 	RECORD_STAT ='O' 
			;
		END;*/
		dbg('pkfundid'||pkfundid);
		dbg('pkTransactionType'||pkTransactionType);
		dbg('pkUHId'||pkUHId);
		dbg('ipAppDate'||ipAppDate);
		spGetCutoffTime_custom(pkfundid, pkTransactionType, 'A', pkUHId, ipAppDate,tcutofftime);
		dbg('tcutofftime'||tcutofftime);
	-- Navtika : HSBC : TAO : Extended Cut-Off Time Changes: GDTA-13231 : 13-MAR-2025 : Ends
	END IF;
	
	IF NVL(tcutofftime,'0') = 0 THEN
		BEGIN
			SELECT 	NVL(MIN(CUTOFFTIMEINMINS),0)
			INTO	tcutofftime
			FROM 	FundIntermediaCutOffTbl_Custom
			WHERE 	FUNDID = pkfundid
			AND 	TRANSACTIONTYPE = pkTransactionType
			AND 	AUTH_STAT = 'A'
			AND 	INTERMEDIARYTYPE = 'G'
			AND 	RECORD_STAT ='O' 
			AND 	INTERMEDIARYID IN (SELECT LegalEntity
									FROM	FundDemographicsTbl
									WHERE FundID = pkfundid 
									AND RuleEffectiveDate = (SELECT Max(RuleEffectiveDate) 
															FROM FundDemographicsTbl
															WHERE FundID = pkfundid AND RuleEffectiveDate <= ipAppDate
															--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
															--AND Auth_stat = 'A'
															AND ONCE_AUTH ='Y' AND RECORD_STAT ='O'));
															--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
		END;
	END IF;
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::18/07/2019 ::End
	--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS - 30174 :: Ashutosh :: 31-MAY-2023 :: Starts
	pkSegCount := -1;
	spCmnCheckClientCtry('TRSGEODCUTOFFAP', tSegEodCutOffApp, pkgGlobal.ModuleID);
	dbg('ipTransactionType : '||ipTransactionType);
	dbg('ipFundID : '||ipFundID);
	dbg('tSegEodCutOffApp : '||tSegEodCutOffApp);
	IF (ipTransactionType = '05' AND tSegEodCutOffApp <> 0 ) THEN
		DBG('inside segment cut off check ');
		BEGIN
			SELECT COUNT(1)
			into pkSegCount
			from Eodseglogtbl where logfunction = 'EOD Cycle'
			and LogMessage = 'I-EODStart#Activity Started'
			and SegmentId = ( select segmentid from FUNDPREFERENCEHDRTBL where fundid = ipFundID )
			and LogAppldate = ( select DATETODAY from 
								sysparamsegtbl 
								where segmentid = ( select segmentid from FUNDPREFERENCEHDRTBL where fundid = ipFundID ) );
			DBG('pkSegCount : '||pkSegCount);
			IF pkSegCount > 0 THEN
				SELECT LogDate
				into tTransactionCutOffTime
				from Eodseglogtbl where logfunction = 'EOD Cycle'
				and LogMessage = 'I-EODStart#Activity Started'
				and SegmentId = ( select segmentid from FUNDPREFERENCEHDRTBL where fundid = ipFundID )
				and LogAppldate = ( select DATETODAY from 
									sysparamsegtbl 
									where segmentid = ( select segmentid from FUNDPREFERENCEHDRTBL where fundid = ipFundID ) );
				DBG('tTransactionCutOffTime for the fund segment '||to_char(tTransactionCutOffTime,'hh24:mi'));
				DBG('tTransactionCutOffTime for the fund segment '||tTransactionCutOffTime);
				pkSegCount := -2;
			END IF;
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				DBG('no data found for segment EOD cycle starting ...');
			WHEN OTHERS THEN
				DBG('in others for segment EOD cycle starting or not ...');
		END;
	END IF;
	DBG('pkSegCount finally : '||pkSegCount);
	
	IF pkSegCount IN (-1,-2) THEN 
	--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS - 30174 :: Ashutosh :: 31-MAY-2023 :: Ends

		Dbg('CUT OFF TIME ARRIVED IS:::  '|| tcutofftime || '  ' || to_char(tTransactionCutOffTime, 'hh24:mi'));
		Dbg(TO_CHAR(ipAppDate,'DD/MM/YYYY') || ' ' || TO_CHAR(pkTxnRcdTime,'hh24:mi'));
		Dbg(TO_CHAR(ipAppDate,'DD/MM/YYYY') || ' ' || TO_CHAR(tTransactionCutOffTime + tcutofftime/1440,'HH24:MI'));
		IF TO_DATE(TO_CHAR(ipAppDate,'DD/MM/YYYY') || ' ' || TO_CHAR(pkTxnRcdTime,'HH24:MI'),'DD/MM/YYYY HH24:MI') <=
		TO_DATE(TO_CHAR(ipAppDate,'DD/MM/YYYY') || ' ' || TO_CHAR(tTransactionCutOffTime + tcutofftime/1440,'HH24:MI'),'DD/MM/YYYY HH24:MI') THEN
				Dbg (' Transaction Date is entered before cut--offtime ');
				opTransactionDate:= pktxndate;
				-- Ajay@HSBC UAT/4126 Start
				-- Lux Business wants to skip Future Dated Warning for all the Electronic Trades.
				IF pkgTransactionStructures.pblncalledfrombulk THEN
					pkgTxnBll_custom.SkipFutDtWarn := True;
				END IF;
				-- Ajay@HSBC UAT/4126 End
		ELSE
			Dbg (' Transaction Date is entered After cut--offtime ');
					--Pavitra - IFS-ORA595-FCIS 6.5.0.0.0$HSBCHK_R24-CR-2676 12-11-2012 - Start
			pkgTxnBll_custom.SkipFutDtWarn := True;
			Dbg('skipfutdtwarn made true3');
			--Pavitra - IFS-ORA595-FCIS 6.5.0.0.0$HSBCHK_R24-CR-2676 12-11-2012 - End
			spfmggetcalendardetails(pktxndate  --ipappdate
									, 1                --ipnumberofdayspre
									, 1                --ipnumberofdaysnext
									, pkmoduleid
									, tFundHoliday
									, tFundPreviousWorkDate
									, tFundNextWorkDate
									, opErrorCode
									, opErrorDesc
									, pkfundid
									, 'F'
									);
			--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::13/08/2019 ::Start						
			Dbg('tFundHoliday ==>'||tFundHoliday);
			
			
			--FCIS_12.4.0.0.0$HSBCHK_R11 CODEMERGE - ARKADEEP CHANGES FOR ::CODEMERGE ISSUE 268::16-JAN-2020::STARTS						
			Dbg('pkgUKHSBCSPECIFIC::'||pkgUKHSBCSPECIFIC);
			IF NVL(pkgUKHSBCSPECIFIC,'2') = 2 THEN
				spCmnCheckClientCtry('UKHSBCSPECIFIC',pkgUKHSBCSPECIFIC,pkgGlobal.ModuleId);
				DBG('pkgUKHSBCSPECIFIC>>'||pkgUKHSBCSPECIFIC);
			END IF;
			DBG('PkgUKHSBCSPECIFIC>>'||PkgUKHSBCSPECIFIC);
			IF NVL(PkgUKHSBCSPECIFIC,0) <> 0 THEN
				IF tFundHoliday <> 0 THEN
					opTransactionDate:= tFundNextWorkDate;
				ELSE
					opTransactionDate:= pktxndate;
				END IF;		
			ELSE
			--FCIS_12.4.0.0.0$HSBCHK_R11 CODEMERGE - ARKADEEP CHANGES FOR ::CODEMERGE ISSUE 268::16-JAN-2020::ENDS
			--IF tFundHoliday <> 0 THEN
				opTransactionDate:= tFundNextWorkDate;
			--ELSE
				--opTransactionDate:= pktxndate;
			--END IF;
			--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Christy ::Transaction date validation process change::13/08/2019 ::End
			--FCIS_12.4.0.0.0$HSBCHK_R11 CODEMERGE - ARKADEEP CHANGES FOR ::CODEMERGE ISSUE 268::16-JAN-2020::STARTS
			END IF;
			--FCIS_12.4.0.0.0$HSBCHK_R11 CODEMERGE - ARKADEEP CHANGES FOR ::CODEMERGE ISSUE 268::16-JAN-2020::ENDS
			Dbg('opTransactionDate ==>'||opTransactionDate);
		END IF;
		-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#57 Start
		--  ELSE
		-- opTransactionDate := pktxndate;
	--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS - 30174 :: Ashutosh :: 31-MAY-2023 :: Starts
	END IF;
	--FCIS_14.7.0.0.0$HSBCMINT :: HSSIS - 30174 :: Ashutosh :: 31-MAY-2023 :: Ends
	END IF;--pktxndate <> ipAppDate


    -- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#57 End

	opErrorCode :=	'I-SUCCESS';
	opErrorDesc :=	sfgeterrormessage(opErrorCode, 'Activity Completed', null);

EXCEPTION

    WHEN NO_DATA_FOUND THEN
	    opErrorCode := 'E-SQLERR';
		opErrorDesc := sfgeterrormessage(opErrorCode, Substr(SQLERRM,1,200), null);
	WHEN OTHERS THEN
		opErrorCode := 'E-SQLERR';
		opErrorDesc := sfgeterrormessage(opErrorCode, Substr(SQLERRM,1,200), null);
END spGetTxnDateWithTxnCutOfNotApp;

--------------------------------------------------------------------------------------------------------

BEGIN
    Dbg('Inside spGetTxnDtWithCutOff_h_custom procedure');
    Dbg('First line of the procedure, transaction date herte is : ' || ipTxnDate);
    BEGIN
		Dbg('AJAY VALUES ' || pkfundid || pkRuleEffectiveDate || pkTransactionType);
		--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: Start
		/*
		SELECT NVL(a.TRADECUTOFFAPPLICABLE,0), NVL(b.TRADECUTOFFDAY,0), NVL(b.TRADECUTOFFWEEK,0), NVL(b.TRADECUTOFFMONTH,0), NVL(a.PRICEFREQUENCY,'~')
			,a.TRADECUTOFFHOLIDAYRULE, NVL(a.TRADECUTOFFCALENDARBASIS,'C')    
		*/
		SELECT NVL(b.TRADECUTOFFAPPLICABLE_CUSTOM,0), NVL(b.TRADECUTOFFDAY,0), NVL(b.TRADECUTOFFWEEK,0), NVL(b.TRADECUTOFFMONTH,0), NVL(a.PRICEFREQUENCY,'~')
			,b.TRADECUTOFFHOLIDAYRULE_CUSTOM, NVL(b.TRADECUTOFFCALENDARBASIS_CUS,'C')
		--FCIS_12.3.0.0.0$HSBCHK_R2 :: Joseph R K :: 24-Jan-17 :: End
		-- Praveen HSBC UAT/3494 - Start
		-- Ajay Change Start
		, NVL(a.PRICEDAY, 0)
		-- Ajay Change End
		-- Praveen HSBC UAT/3494 - End
		INTO tTradeCutOffApp, pkTradeCutOffDay, pkTradeCutOffWeek, pkTradeCutOffMonth, pkcutofffreq
		,pktxnholidayrule, pktxncalendarbasis
		-- Praveen HSBC UAT/3494 - Start
		-- Ajay Change Start
		, pkPriceDay
		-- Ajay Change End
		-- Praveen HSBC UAT/3494 - End
		FROM SpecificFundPriceDateSetuptbl a, specificfpdatesetuptbl_custom b
		WHERE a.FundID = pkfundid
		AND a.RuleEffectiveDate = pkRuleEffectiveDate
		AND a.TransactionType = pkTransactionType
		AND a.FundID = b.FundID
		AND a.RuleEffectiveDate = b.RuleEffectiveDate
		AND a.TransactionType = b.TransactionType
		--AND AuthType = 'A'
		;

    EXCEPTION
	    WHEN NO_DATA_FOUND THEN
		    Dbg('Inside spGetTxnDtWithCutOff_h_custom procedure2');
            Dbg(substr(sqlerrm,1,100));
            operrorcode     := 'E-SQLERR';
            operrormsg      := 'error in spGetTxnDtWithCutOff_h_custom ' || substr(sqlerrm,1,100);
            RETURN;		
	    		
        WHEN OTHERS THEN
        	-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#13 Start
        	/*
            Dbg('Inside spGetTxnDtWithCutOff_h_custom procedure2');
            Dbg(substr(sqlerrm,1,100));
            operrorcode     := 'E-SQLERR';
            operrormsg      := 'error in spGetTxnDtWithCutOff_h_custom ' || substr(sqlerrm,1,100);
            RETURN;
            */
            tTradeCutOffApp := 0;
            -- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#13 End
	    
    END;
	Dbg('Inside spGetTxnDtWithCutOff_h_custom procedure3 ' || tTradeCutOffApp);

    SELECT DATETODAY INTO pkAppDate FROM SYSPARAMTBL WHERE FPKEY = 'TAMF';

	IF tTradeCutOffApp = 0 THEN
		spGetTxnDateWithTxnCutOfNotApp(
									pkAppDate  -- app Date
									,operrorcode
									,operrormsg
									,opTxnDate
									);
		IF operrorcode <> 'I-SUCCESS' THEN
			operrorcode := 'I-FAIL';
			operrormsg  := 'Error in spgetTransactionDateForFund';
		END IF;
		Dbg(' just before return ' || opTxnDate);

		IF sfFMGIsHoliday(TO_CHAR(opTxnDate,'dd/mm/yyyy'),pkfundid,'F') THEN
			spfmggetcalendardetails(opTxnDate  --ipappdate
									, 1                --ipnumberofdayspre
									, 1                --ipnumberofdaysnext
									, pkmoduleid
									, tFundHoliday
									, tFundPreviousWorkDate
									, tFundNextWorkDate
									, operrorcode
									, operrormsg
									, pkfundid
									, 'F'
									);

			IF tFundHoliday <> 0 THEN
				opTxnDate:= tFundNextWorkDate;
			ELSE
				opTxnDate:= opTxnDate;
			END IF;
			Dbg(' just before return2 ' || opTxnDate);
		END IF;
		RETURN;
    END IF;
	Dbg('Before calling spcutoff');
	-- Praveen HSBC UAT/3494 - Start
  	-- Ajay Change Start
	IF pkTransActionType = '02' AND ipRefType = 'PS' THEN
		BEGIN
			SELECT NVL(a.PRICEFREQUENCY, '~'), NVL(a.PRICEDAY,0), NVL(b.TRADECUTOFFDAY,0), NVL(b.TRADECUTOFFWEEK,0)
			INTO   pkFromPriceFreq, pkFromPriceDay, pkFromTradeCutOffDay, pkFromTradeCutOffWeek
			FROM SpecificFundPriceDateSetUpTbl a, specificfpdatesetuptbl_custom b
			WHERE a.FundID = ipFromfundid
			AND a.RuleEffectiveDate = (Select Max(RuleEffectivedate)
									FROM FundDemoGraphicsTbl
									WHERE FundId =  ipFromfundid
									And  RuleEffectiveDate <= ipFromTxnDate
									--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
									--AND  Auth_stat = 'A'
									AND ONCE_AUTH ='Y' AND RECORD_STAT ='O')
									--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends

			--AND AuthType = 'A'
			AND a.ForwardPricing <> 0
			AND a.FundID = b.FundID
			AND a.RuleEffectiveDate = b.RuleEffectiveDate
			AND a.TransactionType = b.TransactionType
			AND ROWNUM < 2
			;
		EXCEPTION
		
		    WHEN NO_DATA_FOUND THEN
                pkFromPriceFreq 		:= '~';
				pkFromPriceDay			:= 0;
				pkFromTradeCutOffDay	:= 0;
				pkFromTradeCutOffWeek	:= 0;		
			WHEN OTHERS THEN
				pkFromPriceFreq 		:= '~';
				pkFromPriceDay			:= 0;
				pkFromTradeCutOffDay	:= 0;
				pkFromTradeCutOffWeek	:= 0;
		    	
		END;
		IF ((pkcutofffreq = 'W' AND pkFromPriceFreq = 'W') OR (pkcutofffreq = 'M' AND pkFromPriceFreq = 'M')) AND pkFromTradeCutOffDay = pkTradeCutOffDay AND pkFromPriceDay = pkPriceDay THEN
			Dbg(' I ma hswtyduisgd ');
			spcutoff_fromFund();
		END IF;
	END IF;
	Dbg(' @@@@@@@@@@@pkTransactionType ' || pkTransactionType || ipRefType || ' pkTxnDate ' || pkTxnDate || ' ' || ipOrigTxnRcdDate || ' pkcutofffreq ' || pkcutofffreq || ' pkFromPriceFreq ' || pkFromPriceFreq);
	--IF pkTransactionType = '02' AND ipRefType = 'PS' AND pkTxnDate <> ipOrigTxnRcdDate THEN
	/*
	In case of Pseudo Switch Between two Weekly-Weekly or Monthly-Monthly funds having same Trade Cut Off day and Price Day, we have to check Cut-Off for
	Switch-In leg instead of blindly taking it as CutOff not happened.
	*/
	IF pkTransactionType = '02' AND ipRefType = 'PS' AND pkTxnDate <> ipOrigTxnRcdDate AND NOT (((pkcutofffreq = 'W' AND pkFromPriceFreq = 'W') OR (pkcutofffreq = 'M' AND pkFromPriceFreq = 'M')) AND pkFromCutOffHappened = FALSE) THEN
	-- AJAY CHANGE END
		Dbg(' inside if onxsxcd ');
		-- Praveen HSBC UAT/3494 - End
		pkCutOffHappened := FALSE;
	ELSE
		Dbg(' here inside else ');
		spcutoff;
	End If;
	IF pkgerror.errorcode <> 'I-SUCCESS' THEN
		raise gettxnerr;
	END IF;

	IF pkCutOffHappened THEN
		Dbg('pkCutOffHappened is true SPGETTXNDATE '||pktxndate);
		spgettxndates(pktxndate);
		-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#65 Start
		--IF pktxndate = ipTxnDate THEN
  		IF pktxnholidayrule = 'A' THEN
  			IF pktxncalendarbasis IN ('C', 'F') THEN
            	txnDateHoliday := sfFMGIsHoliday(TO_CHAR(ipTxnDate,'dd/mm/yyyy'),pkfundid,'F');
       		ELSIF pktxncalendarbasis = 'S' THEN
            	txnDateHoliday := sfFMGIsHoliday(TO_CHAR(ipTxnDate,'dd/mm/yyyy'),'SYSTEM','S');
       		END IF;
    	END IF;
    	Dbg('pktxndate '||pktxndate);
    	Dbg('ipTxnDate '||ipTxnDate);
    	if txnDateHoliday then
    		Dbg('True');
    	else
    		Dbg('False');
    	end if;
    	-- Praveen HSBC UAT/3437 - Start
    	--IF pktxndate <= ipTxnDate OR txnDateHoliday THEN
    	Dbg('pktxnholidayrule '||pktxnholidayrule);
    	IF txnDateHoliday Or (pktxndate <= ipTxnDate And pktxnholidayrule = 'A') THEN
    	-- Praveen HSBC UAT/3437 - End
    	-- Ajay@IFS-ORA233-ORA-242-ORA-265-FCIS 6.5.0.10.0HSBCHK::ITR1 SFR#65 End
			spgettxndates(pktxndate + 1);
		End If;
		IF pkgerror.errorcode <> 'I-SUCCESS' THEN
			raise gettxnerr;
		END IF;

		IF pkgerror.errorcode <> 'I-SUCCESS' THEN
			raise gettxnerr;
		END IF;
		-- Ajay@HSBC UAT/4126 Start
		-- If the Date has changed due to Cut-Off, we need to skip Future-Dated Txn Warning
		pkgTxnBll_custom.SkipFutDtWarn := True;
		Dbg('skipfutdtwarn made true3');
		-- Ajay@HSBC UAT/4126 End

	ELSE -- THIS CASE HANDLED
		Dbg('pkCutOffHappened is false SPGETTXNDATE '||pktxndate);
		spgettxndates(pktxndate);
		-- Ajay@HSBC UAT/4126 Start
		-- Lux Business wants to skip Future Dated Warning for all the Electronic Trades.
		IF pkgTransactionStructures.pblncalledfrombulk THEN
			Dbg(' HERE INSIDE BULK ');
			pkgTxnBll_custom.SkipFutDtWarn := True;
		END IF;
		-- Ajay@HSBC UAT/4126 End
	End If;
	--Since cut off is dependant on the txn date, we have to get the txn date first
	--and then calculate the cutoff.
    operrorcode     := 'I-SUCCESS';
    operrormsg      := 'Activity Completed Successfully';
    opTxnDate     := pkouttxndate;

    Dbg('Sucessfull from spGetTxnDtWithCutOff_h_custom'||pkouttxndate);

    RETURN;

EXCEPTION
    WHEN gettxnerr THEN
        operrorcode     := pkgerror.errorcode;
        operrormsg      := pkgerror.description;
                    Dbg('here it is outside2 ' || operrormsg);
    WHEN OTHERS THEN
        Dbg(' inside others ' || substr(sqlerrm,1,100));
        operrorcode     := 'E-SQLERR';
        operrormsg      := 'error in general exception of spGetTxnDtWithCutOff_h_custom ' || substr(sqlerrm,1,100);
        RETURN;
END spGetTxnDtWithCutOff_h_custom;
/