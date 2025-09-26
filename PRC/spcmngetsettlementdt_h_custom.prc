CREATE OR REPLACE PROCEDURE spCmnGetSettlementDt_h_Custom
(
ipUnitholderID        IN UnitHolderFundTbl.UnitHolderID%TYPE,
ipFundID              IN UnitHolderFundTbl.FundID%TYPE,
ipTransactionType     IN ConsolidatedTxnTbl.TransactionType%TYPE,
ipTransactionDate     IN ConsolidatedTxnTbl.TransactionDate%TYPE,
ipTransactionCurrency IN ConsolidatedTxnTbl.TransactionCurrency%TYPE,
ipAgentCode           IN ConsolidatedTxnTbl.AgentCode%TYPE,
ipUHAccountType       IN UnitHolderInfoTbl.UHAccountType%TYPE,
ipModuleID            IN VARCHAR2,
opErrorCode           OUT spResultTbl.ErrorCode%TYPE,
opErrorNumber         OUT spResultTbl.ErrorNumber%TYPE,
opErrorMessage        OUT spResultTbl.Description%TYPE,
opSettlementDate      OUT DATE
--Prakash@FCIS9.1 - Spot AND Forward FX Rate - 22/03/2010 - Start
,
ipSubPaymentMode IN ModeOfPaymentTbl.SubPaymentMode%TYPE,
ipRefType        IN ConsolidatedTxnTbl.RefType%TYPE,
opFXDealDate     OUT DATE,
opFXValueDate    OUT DATE
--Prakash@FCIS9.1 - Spot AND Forward FX Rate - 22/03/2010 - End
)
IS
	/*------------------------------------------------------------------------------------------
    ** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
    ** Copyright © 1995 - 2022  Oracle and/or its affiliates.  All rights reserved.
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

    Package Name        :  spCmnGetSettlementDt_h_Custom
    Written by          :  Pankaj Kumar Gupta
    Date of creation    :  06-FEB-2004
    **  Last modified on     :   Suman Kumar
    **  Last modified reason :   29-Oct-2004
    **  Last Modified By     :   AFS Retro Testing *FCIS5.9 SCF4
    **  Last Modified By    : Raman
    **  Last modified on    : 11-06-2006
    **  Reason              : FCIS6.3-Added Additional Payment Details Column for TxnSettlementTbl-ITR1-SCF#267

    **  Last modified on     :   Sajosh
    **  Last modified reason :   31/01/2011
    **  Last Modified By     :   Fcis 9.2 Extensibility Changes

    **  Last Modified By     : Salonee Madan
    **  Last Modified On     : 20-May-2016
    **  Last Modified Reason : FCIS_12.1.0.0.0$HSBCHK_R1 - HSBC Migration
    **  Search String        : FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing
    **********************************************************************************************/

	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
	--"SettlementCycleTbl" has been replaced by "SettlementCycleTbl_Custom"
	--"ipAgentCode" has been replaced by "pkgAgentCode"
	pkgTxn       	pkgTransactionBll.ty_txntype;
	pkgAgentCode 	ConsolidatedTxnTbl.AgentCode%TYPE;
	tAgentCode	ConsolidatedTxnTbl.AgentCode%TYPE;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End

	pkActualTransactionDate Date; --Karthik Ravi 12.4 Sanity Test #48

	--Madhusoodanan GTAP CR2342 09-JUN-2009 start
	tAMCID UnitHolderTbl.AMCID%TYPE;
	--Madhusoodanan GTAP CR2342 09-JUN-2009 end
	tSysDerivedSettDate	Date;
	---FCIS_12.3.0.0.0$HSBCHK_R2 :: IUT  :: Sahana:: 06-Dec-16 :: Start
	tsettleactualvalue Number;
	tsettlecontractvalue Number;
	tsettlementtype fundcustominfotbl_custom.settlementtype%type;
	--FCIS_12.3.0.0.0$HSBCHK_R2 :: IUT  :: Sahana:: 06-Dec-16 :: End

	--Pankaj R5 Start
	tSettlementMethod Varchar2(1);
	tFBCHolApp   Txnprocessingrulestbl_Custom.Fbccalendarapp%type;
	--Pankaj R5 Start
	tSwitchLag     			PseudoSwitchLagDetTbl.SwitchLag%TYPE := 0;
	tCalendarBasis 			PseudoSwitchLagDetTbl.CalendarBasis%TYPE;
	tDateDerivationBasic 	PseudoSwitchLagHdrTbl_Custom.DerivationIndicator%Type;
	tPSLagOption   			PseudoSwitchLagDetTbl.PSLagOption%TYPE;

	--Tanmay--SETTLMENTDATE
	tDateDerivedSwitchOut 	PSEUDOSWITCHDETAILSTBL_CUSTOM.SUBSCRIPTIONTRANSACTIONDATE%TYPE;
	tToSkipOrNot 			PSEUDOSWITCHDETAILSTBL_CUSTOM.DATEDERIVEDDROMLAG%TYPE;
	tSwichLagMaintanceExist        VARCHAR2(1):='N';
	   --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint26 :: UKTA-13468 :: Sandhya Mupparaju ::18-Oct-2019 :: Starts
    tUKSpecific             NUMBER;
    --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint26 :: UKTA-13468 :: Sandhya Mupparaju ::18-Oct-2019 :: Ends
	--FCIS_12.4.0.0.0$HSBCHK_R9 (2243- Negative payment lag change) :: SAGAR :: to skip negative payment lag check - 13:Dec:2018 -- START
    tnegativepaymentlag         VARCHAR2(1) := 'N'; 
	--FCIS_12.4.0.0.0$HSBCHK_R9 (2243- Negative payment lag change) :: SAGAR :: to skip negative payment lag check - 13:Dec:2018 -- END
	--SAMEER R8 START
	--Pranath@UAT/1365 Changes 10-FEB-21 Starts
	--tDescription VARCHAR2(20);
	--Pranath@UAT/1365 Changes 10-FEB-21 Ends
	--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- START
	tTBCHolApp   Txnprocessingrulestbl_Custom.Tbccalendarapp%type;
	tpEntityIDTemp       HolidayTbl.EntityID%TYPE;
	tpEntityTypeTemp     HolidayTbl.EntityType%TYPE;
	--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS
	--FCIS_12.4.0.0.0$HSBCHK_R13_CDSC :: Pooja Yadav :: 26-Mar-2020 :: Starts
	tpcdscSETTLEMENTDATE   	consolidatedtxntbl.SETTLEMENTDATE%TYPE;
	tCDSCCONVOPTION			fundcustominfotbl_custom.CDSCCONVOPTION%TYPE;
	--FCIS_12.4.0.0.0$HSBCHK_R13_CDSC :: Pooja Yadav :: 26-Mar-2020 :: Ends
	--Harish@UAT/1090 Changes 09-JUL-20 Starts
	--Harish@UAT/1219 Changes 08-SEP-20 Starts
	--tFUNDID VARCHAR2(6) := NULL;
	tFUNDID CONSOLIDATEDTXNTBL.FUNDID%TYPE;
	t03TRANSACTIONDATE CONSOLIDATEDTXNTBL.TRANSACTIONDATE%TYPE;
	t03SettlementDate CONSOLIDATEDTXNTBL.SETTLEMENTDATE%TYPE;
	t03FromPriceDate CONSOLIDATEDTXNTBL.FROMPRICEDATE%TYPE;
	t03DealingDate CONSOLIDATEDTXNTBL.DEALINGDATE%TYPE;
	tLagOptionDate			SysParamTbl.DateToday%TYPE;
        --Harish@UAT/1219 Changes 08-SEP-20 Ends
	--Harish@UAT/1090 Changes 09-JUL-20 Ends
	--Harish@UAT/1124 Changes 24-JUL-20 Starts
	tBSFORWARDFX	CLIENTCTRYAMCTBL_CUSTOM.FUNCTIONAPPLICABLE%TYPE := 0;
	--tAMCID	CLIENTCTRYAMCTBL_CUSTOM.AMCID%TYPE;
	--Harish@UAT/1124 Changes 24-JUL-20 Ends
	-- FCIS_12.1.0.0.0$HSBCHK_Sprint6 :: settlement due date logic of Mode of Payment :: Subasre :: 31-Aug-2020 :: Start
	tMOPSettlementAppliable  clientctryamctbl_custom.FunctionApplicable%TYPE :=0 ;
	-- FCIS_12.1.0.0.0$HSBCHK_Sprint6 :: settlement due date logic of Mode of Payment :: Subasre :: 31-Aug-2020 :: END
	--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: starts
	tPSCMNSETTLEDT			ClientCtryTbl.FunctionApplicable%TYPE := 0;
	--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: ends	
	CURSOR c_DistRule(p_InvAccType SettlementCycleTbl_Custom.AccountType%TYPE) IS
		SELECT *
		  FROM SettlementCycleTbl_Custom A
		 WHERE AgentCode = pkgAgentCode
		   AND TransactionType = ipTransactionType
		   AND AccountType = p_InvAccType
		   --AND Auth_Stat = 'A'
		   And Once_Auth = 'Y'
			  --Madhusoodanan GTAP CR2342 09-JUN-2009 start
		   AND AMCID = tAMCID
			  --Madhusoodanan GTAP CR2342 09-JUN-2009 end
		   AND EffectiveDate = (SELECT MAX(EffectiveDate)
								  FROM SettlementCycleTbl_Custom b
								 WHERE b.agentcode = pkgAgentCode
									  --Vazeem@HSBC FCIS6.5 UAT/2165 8/10/2009 Start
								   AND b.AMCID = tAMCID
									  --Vazeem@HSBC FCIS6.5 UAT/2165 End
								   --AND b.Auth_Stat = 'A'
								   And Once_Auth = 'Y'
								   --AND Effectivedate <= ipTransactionDate);
								   AND Effectivedate <= pkActualTransactionDate);


	CURSOR c_UHAccountType IS
		SELECT UHAccountType
		  FROM UnitHolderInfoTbl
		 WHERE UnitHolderID = ipUnitholderID
		--AND    Auth_Stat ='A'
		;

	CURSOR c_TxnProcRuleTbl IS
		SELECT a.*, b.IgnoreSettlementCycle, b.PayLagCurrency --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016
		--Pankaj R5 Start
		,b.settlementmethod
		,b.FBCCalendarApp
           --FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- START
           	,b.TBCCalendarApp
           --FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS
		--Pankaj R5 End
  	  FROM TxnProcessingRulesTbl a, TxnProcessingRulesTbl_Custom b --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016
		 WHERE a.FundID = ipFundID
			  -- FCIS9.2 Changes By Nitesh Chaturvedi on 03-01-2011
			  --AND     a.Auth_Stat='A'
			  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
		   AND a.FundID = b.FundID(+)
		   AND a.RuleEffectiveDate = b.RuleEffectiveDate(+)
		   AND a.TransactionType = b.TransactionType(+)
			  --AND   a.AuthType          = 'A'
			  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
		   AND a.TransactionType = ipTransactionType
		   AND a.RuleEffectiveDate = (SELECT MAX(RuleEffectiveDate)
										FROM FundDemoGraphicsTbl b
									   WHERE FundID = ipFundID
											-- FCIS9.2 Changes By Nitesh Chaturvedi on 03-01-2011
										 AND Once_Auth = 'Y'
										 AND Record_Stat = 'O'
											--AND   Auth_Stat       ='A'
										 --AND RuleEffectiveDate <= ipTransactionDate);
										 AND RuleEffectiveDate <= pkActualTransactionDate);


	tAFSSpecific   NUMBER := 0;
	tRowFetched    NUMBER := 0;
	tUHAccountType UnitHolderInfoTbl.UHAccountType%TYPE := ipUHAccountType;

	tPaymentLag SettlementCycleTbl_Custom.PayMentLag%TYPE;
	tLagBasis   SettlementCycleTbl_Custom.PaymentLagBasis%TYPE;
	tSTFreq     SettlementCycleTbl_Custom.SettlementFrequency%TYPE;
	tSTDay      SettlementCycleTbl_Custom.SettlementDay%TYPE;

	tEntityID   HolidayTbl.EntityID%TYPE;
	tEntityType HolidayTbl.EntityType%TYPE;

	tSettlementDate DATE;
	tTempTxnDate    DATE;
	tStartDate      DATE;
	tEndDate        DATE;

	tErrorCode    spResultTbl.ErrorCode%TYPE;
	tErrorNumber  spResultTbl.ErrorNumber%TYPE;
	tErrorMessage spResultTbl.Description%TYPE;

	ExitExcep EXCEPTION;

	--Raman Starts Changes on 02-May-2006 - HSBC - FCIS6.3 -PWT3.9
	CURSOR Cur_CcyCutOffTime IS
		--Sanjay Ajit @ HSBC UAT 12.3/86 on 6th March 2017 Starts
		--Two Cuto off time fields are there in CURRENCYCUTOFFTBL; field displayed in maintenace/displayed on screen is Cut_Off_Time, hence changing it to the same
		--SELECT CutOffTime
		SELECT Cut_Off_Time
		--Sanjay Ajit @ HSBC UAT 12.3/86 on 6th March 2017 Ends
		  FROM CurrencyCutOffTbl
		 WHERE CurrencyCode = ipTransactionCurrency
		   AND Auth_Stat = 'A';

	tCurrencyCutOfftime DATE;
	--Raman Ends Changes on 02-May-2006 - HSBC - FCIS6.3 -PWT3.9

	--Prakash@FCIS9.1 - Spot AND Forward FX Rate - 22/03/2010 - Start
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
	/* In DOT NET, its tVar, in Java its opVar
    tholiday            Number;
    tpreviousworkdate Date;
    tnextworkdate   Date;
    */
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
	opHoliday         NUMBER;
	opPrevWorkingDate DATE;
	opNextWorkingDate DATE;
	-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 Start
	--v_SHR                 VARCHAR2(1);
	v_SHR VARCHAR2(1) := 'A';
	-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 End
	--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR1 SFR#19 Salonee :: 11-Apr-2011 :: End
	--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 18-Apr-2011 :: Start
	newTxnDate           DATE;
	new_Count            NUMBER;
	newtpSettlementDate  DATE;
	tNewPreviousWorkDate DATE;
	--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 18-Apr-2011 :: End
	--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
	tPriceCurrencyParam ClientCtryTbl.FunctionApplicable%TYPE := 0;
	tSwitchCutOff       ClientCtryTbl.FunctionApplicable%TYPE := 0;
	--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
	-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 Start
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
	--tPayLagCurr       TxnProcessingRulesTbl.PayLagCurrency%TYPE           := NULL;
	tPayLagCurr TxnProcessingRulesTbl_Custom.PayLagCurrency%TYPE := NULL;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
	--Salonee IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Settlement Due Date calculation Start
	tPlatformCalendarExists VARCHAR2(1) := 'N';
	tPlatformValue          ParamsTbl.ParamValue%TYPE;
	tCommunicationMode      ConsolidatedTxnTbl.CommunicationMode%TYPE;
	tPlatNewSettlementDate  DATE;
	--Neha Angrish@FCIS12.1 R4 - Forward FX changes 12-sep-2017 - Start
	--tFwdFXRate              ClientCtryTbl.FunctionApplicable%TYPE;
	tFwdFXRate              EntityBaseTbl_custom.ForwardFX%TYPE;
	--Neha Angrish@FCIS12.1 R4 - Forward FX changes 12-sep-2017 - End
	tAllocationLag          TxnProcessingRulesTbl.AllocationLag%TYPE;
	tAllocationLagBasis     TxnProcessingRulesTbl.AllocLagCalendarBasis%TYPE;
	tpEntityID              HolidayTbl.EntityID%TYPE;
	tpEntityType            HolidayTbl.EntityType%TYPE;
	--Salonee IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Settlement Due Date calculation End
	tMaxClearingPeriod ModeOfPaymentTbl.MaxClearingPeriod%TYPE;
	--Prakash@FCIS9.1 - Spot and Forward FX Rate - 22/03/2010 - End
	tFundbaseccy Funddemographicstbl.Fundbasecurrency%type;
	--FCIS_12.4.0.0.0$HSBCHK_R6 :: Settlement Processing :: Tanmay :: :: Start
	tLegalNewSettlementDate  	DATE;
	tSettlementCalendarExists 	VARCHAR2(1) := 'N';
	--FCIS_12.4.0.0.0$HSBCHK_R6 :: Settlement Processing :: Tanmay :: :: End
	--FCIS_12.4.0.0.0$HSBCHK_R8 :: SAR FUNDS:: SAMEER :: :: Starts
	tpTempFxValDate       DATE;
	--FCIS_12.4.0.0.0$HSBCHK_R8 :: SAR FUNDS:: SAMEER :: :: Starts
	--FCIS_12.4.0.0.0$HSBCHK_R8  :: Thulasiram.s :: IUT1#119 :: 23-oct-2018 - Start
	tHolidayCount			NUMBER(3) := 0;
	--FCIS_12.4.0.0.0$HSBCHK_R8  :: Thulasiram.s :: IUT1#119 :: 23-oct-2018 - End
	tholidaydays			NUMBER;		--FCIS_12.4.0.0.0$HSBCHK_R8 :: Thulasiram.s ::  25-dec-2018  :: FCIS124000HSBCHKR8-346 :: Start
	--Pranath@UAT/1365 Changes 10-FEB-21 Starts
	tFxValueDateApplicable			FUNDCUSTOMINFOTBL_CUSTOM.FXVALUEDDAPPLICABLE%TYPE;
	--Pranath@UAT/1365 Changes 10-FEB-21 Ends
	-----------------------------------------------------------------------------------------------
	PROCEDURE Dbg(p_msg VARCHAR2) IS
		l_Msg VARCHAR2(32767);
	BEGIN
		l_Msg := 'spCmnGetSettlementDt_h_Custom ==>' || p_Msg;
		Debug.Pr_Debug('UT', l_Msg);
	END Dbg;

	/*
    This FUNCTION has been written to get the date immediately preceeding the date, obtained after applying the Payment Lag.
    Used in Prior Case to determine whether the date was obtained after applying 'After' holiday rule or not.
    */
	FUNCTION getOrigSettlementDate(ipSettlementDate IN DATE, ipEntityType IN HolidayTbl.EntityType%TYPE, ipEntityId IN HolidayTbl.EntityID%TYPE)
		RETURN DATE IS
		WeekendBit1         NUMBER(1) := 0;
		WeekendBit2         NUMBER(2) := 0;
		tWeekEndBits        HolidayTbl.WeekendBits%TYPE;
		tOrigSettlementdate DATE;
		tday                NUMBER(1) := 0;
	BEGIN
		Dbg('SP At start of getOrigSettlementDate');
		BEGIN
			SELECT WeekendBits
			  INTO tWeekEndBits
			  FROM HolidayTbl
			 WHERE EntityType = ipEntityType
			   AND EntityID = ipEntityId
			   --AND Auth_Stat = 'A';
			   And Once_Auth = 'Y';
		EXCEPTION
		    WHEN NO_DATA_FOUND THEN
                tWeekEndBits := '1000001';
			WHEN OTHERS THEN
				tWeekEndBits := '1000001';
						
		END;

		WeekendBit1         := INSTR(tWeekEndBits, '1', 1, 1);
		WeekendBit2         := INSTR(tWeekEndBits, '1', 1, 2);
		tOrigSettlementdate := ipSettlementDate - 1;
		dbg('tWeekEndBits ' || tWeekEndBits || ' WeekendBit1 ' || WeekendBit1 || ' WeekendBit2 ' || WeekendBit2 || ' tOrigSettlementdate ' || tOrigSettlementdate);

		LOOP
			If tOrigSettlementdate Is Not Null Then
				tday := TO_NUMBER(TO_CHAR(tOrigSettlementdate, 'D'));
				dbg(' tDAY' || tday);
				IF (((WeekendBit1 > 0 AND tday <> WeekendBit1) OR (WeekendBit1 = 0)) AND ((WeekendBit2 > 0 AND tday <> WeekendBit2) OR (WeekendBit2 = 0))) THEN
					dbg(' INSIDE EXIT ' || tOrigSettlementdate);
					EXIT;
				END IF;
				tOrigSettlementdate := tOrigSettlementdate - 1;
			End If;
		END LOOP;

		RETURN tOrigSettlementdate;
	END getOrigSettlementDate;
	-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 End
	-----------------------------------------------------------------------------------------------------------------
	--Salonee IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Settlement Due Date calculation Start
	FUNCTION sfGetPlatformSettlementDate(ipSettlementDate IN DATE) RETURN DATE IS
		tPlatformSettlementDate DATE;
		tpTempPlatformDate      DATE;
		tpTempPlatPrevDate      DATE;
		blnHoliday              BOOLEAN := FALSE;
		tPlatformTxnDate        DATE;
		--FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes:: 02-Jul_2022 :: Vipul Sinha Starts
		l_count                 Number :=0; 
		l_tbccalendarapp		Txnprocessingrulestbl_custom.tbccalendarapp%Type;
		--FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes:: 02-Jul_2022 :: Vipul Sinha Ends
	BEGIN
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
		Dbg('SP Inside sfGetPlatformSettlementDate: ' || pkgTxn.v_ConsolidatedTxnTbl.CommunicationMode);
		Dbg('Jos@SP Inside sfGetPlatformSettlementDate: ' || pkgtransactionbll.pkgTxn.v_ConsolidatedTxnTbl.CommunicationMode);

		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R2 :: #253 :: Joseph R K :: 12-Sept-16 :: Start
		--tCommunicationMode := pkgTxn.v_ConsolidatedTxnTbl.CommunicationMode;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
		--Keerthi :: MINT :: NSCC CRF2603 missing code ::  18-Aug-2020 ::  changes starts
		--communication mode was coming null when this procedure was called the first time
		--tCommunicationMode := pkgtransactionbll.pkgTxn.v_ConsolidatedTxnTbl.CommunicationMode;
		Dbg('PKGSWIFTTXNUPLOAD.PKCOMMUNICATIONMODE ->'||PKGSWIFTTXNUPLOAD.PKCOMMUNICATIONMODE);
		tCommunicationMode := NVL(pkgtransactionbll.pkgTxn.v_ConsolidatedTxnTbl.CommunicationMode,PKGSWIFTTXNUPLOAD.PKCOMMUNICATIONMODE);
		--Keerthi :: MINT :: NSCC CRF2603 missing code ::  18-Aug-2020 ::  changes ends
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R2 :: #253 :: Joseph R K :: 12-Sept-16 :: End

		dbg('sal tPlatformValue: ' || tPlatformValue || ' and tCommunicationMode: ' || tCommunicationMode);
		IF tCommunicationMode IS NOT NULL THEN
			--tPlatformTxnDate := ipTransactionDate;
			tPlatformTxnDate := pkActualTransactionDate;
			BEGIN
				SELECT 'Y', EntityID
				  INTO tPlatformCalendarExists, tPlatformValue
				  FROM HolidayTbl
				 WHERE EntityType = 'P'
				   --AND Auth_Stat = 'A'
				   And Once_Auth = 'Y'
				   AND EntityID = tCommunicationMode;
			EXCEPTION
			    WHEN NO_DATA_FOUND THEN
                    tPlatformCalendarExists := 'N';
					tPlatformValue          := NULL;
					
				WHEN OTHERS THEN
					tPlatformCalendarExists := 'N';
					tPlatformValue          := NULL;
								
			END;
		END IF;

		IF tPlatformCalendarExists = 'Y' THEN
			tpTempPlatformDate := ipSettlementDate;
			dbg('sal: I am inside the if cond yippie ' || TO_CHAR(tpTempPlatformDate, 'dd/mm/yyyy'));
			/*
            Below Loop will ensure that the Settlement date obtained is neither a Currency holiday
            nor a Fund Holiday nor a NSCC holiday
            */
			dbg('sal: tpTempPlatformDate' || tpTempPlatformDate);
			--FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes:: 02-Jul_2022 :: Vipul Sinha Starts
			Dbg('Going to call spgetnsccsdd_custom_wrapper to derive any NSCC holidays in between' );
			Select Tbccalendarapp into l_tbccalendarapp
			From txnprocessingrulestbl_custom
			where fundid = ipFundID
			And TransactionType = ipTransactionType
			and ruleeffectivedate = (SELECT MAX(ruleeffectivedate)
										  FROM funddemographicstbl b
										 WHERE b.fundid = ipFundID
											   And b.once_auth = 'Y'
											   AND b.latestrule <> 0
											   AND Record_Stat = 'O');
			Dbg('Calling spgetnsccsdd_custom_wrapper with l_tbccalendarapp '||l_tbccalendarapp);                   	
			Dbg('Calling spgetnsccsdd_custom_wrapper with TXN DATE '||ipTransactionDate);
			Dbg('Calling spgetnsccsdd_custom_wrapper with tFBCHolApp '||tFBCHolApp);
			Dbg('Calling spgetnsccsdd_custom_wrapper with tFundbaseccy '||tFundbaseccy);
			IF tCommunicationMode = 'NS' Then
				spgetnsccsdd_custom_wrapper(ipFundID,
											tFBCHolApp,
											tFundbaseccy,
											ipTransactionDate,   	
											ipTransactionType,   	
											ipTransactionCurrency,	
											ipModuleID,          	
											ipRefType, 
											tpTempPlatformDate,
											tPlatformValue,
											l_tbccalendarapp,                             		  
											opErrorCode,         	
											opErrorNumber,       	
											opErrorMessage,
											l_count);   	
				Dbg('tpTempPlatformDate at this point is tpTempPlatformDate ' ||tpTempPlatformDate);
				Dbg('After spgetnsccsdd_custom_wrapper l_count derived is  ' ||l_count);
				IF Nvl(opErrorCode,'I-SUCCESS') = 'I-FAIL' THEN
					RAISE ExitExcep;
				END IF;
			End IF;
			--FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes:: 02-Jul_2022 :: Vipul Sinha Ends
			IF v_SHR = 'A' THEN
				LOOP
					dbg('sal: ipFundId' || ipFundId || ' and ipTransactionCurrency' || ipTransactionCurrency || ' and tPlatformValue' ||
						tPlatformValue);
					IF sfFmgISHoliday(TO_CHAR(tpTempPlatformDate, 'dd/mm/yyyy'), ipFundId, 'F') THEN
						dbg('sal: INSIDE ipFundId' || ipFundId);
						spFmgGetNextWorkDate(tpTempPlatformDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempPlatformDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 ipFundId --ipEntityId
											,
											 'F' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('sal: I am inside the if cond yippie1 ' || TO_CHAR(tpTempPlatformDate, 'dd/mm/yyyy'));
					--FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes:: 02-Jul_2022 :: Vipul Sinha Starts
					--ELSIF sfFmgISHoliday(TO_CHAR(tpTempPlatformDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y') THEN
					ELSIF sfFmgISHoliday(TO_CHAR(tpTempPlatformDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y') And l_tbccalendarapp = 'Y' THEN					
					--FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes:: 02-Jul_2022 :: Vipul Sinha Ends	
						dbg('sal: INSIDE ipTransactionCurrency' || ipTransactionCurrency);
						spFmgGetNextWorkDate(tpTempPlatformDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempPlatformDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 ipTransactionCurrency --ipEntityId
											,
											 'Y' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('sal: I am inside the if cond yippie2 ' || TO_CHAR(tpTempPlatformDate, 'dd/mm/yyyy'));
					ELSIF sfFmgISHoliday(TO_CHAR(tpTempPlatformDate, 'dd/mm/yyyy'), tPlatformValue, 'P') THEN
						dbg('sal: INSIDE tPlatformValue' || tPlatformValue);
						spFmgGetNextWorkDate(tpTempPlatformDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempPlatformDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tPlatformValue --ipEntityId
											,
											 'P' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('sal: I am inside the IF cond yippie3 ' || TO_CHAR(tpTempPlatformDate, 'dd/mm/yyyy'));
					--FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes:: 02-Jul_2022 :: Vipul Sinha Starts
					ElsIF l_count > 0 Then
						dbg('Vipul Sinha: Inside DelaingDate and Settlement holiday NSCC Hoolidays  tPlatformValue with l_count > 0 ::: ' || tPlatformValue);	
						dbg('Vipul Sinha: Inside DelaingDate and Settlement holiday NSCC Hoolidays  tpTempPlatformDate with l_count > 0 ::: ' || tpTempPlatformDate);	
						spFmgGetNextWorkDate(tpTempPlatformDate, 	--ipCurrentDate
											l_count,  				--ipNumberOfDays
											tpTempPlatformDate, 
											opErrorCode,
											opErrorMessage,
											ipModuleID, 
											tPlatformValue,			--ipEntityId
											'P'     				--ipEntityType
											);
						pkgBulkAuthorize_h_Custom.pkg_BulkAuthTxnFlag := 'N';
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						l_count := 0;    --Resetting inbetween NSCC Holidays to Zero as the work is done at this point.
						dbg('Vipul Sinha :: I am inside the IF cond l_count >0 ' || TO_CHAR(tpTempPlatformDate, 'dd/mm/yyyy'));						
					--FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes:: 02-Jul_2022 :: Vipul Sinha Ends
					ELSE
						dbg('sal:yippie 45 ');
						EXIT;
					END IF;
				END LOOP;
				tPlatformSettlementDate := tpTempPlatformDate;
				dbg('Sal: Settlement Due date is when payment lag > 0 ----> ' || tPlatformSettlementDate);
			ELSIF v_SHR = 'P' THEN
				dbg(' I AM HERE BEFORE CALL tpTempPlatformDate IN PRIOR: ' || tpTempPlatformDate || ' tPlatformSettlementDate ' ||
					tPlatformSettlementDate);
				/*
                This block will provide the settlement date when NSCC PLATFORM is maintained AND holiday rule is "Prior".
                */
				tpTempPlatPrevDate := ipSettlementDate;
				LOOP
					dbg('sal: PRIOR ipFundId' || ipFundId || ' and ipTransactionCurrency' || ipTransactionCurrency || ' and tPlatformValue' ||
						tPlatformValue);
					IF sfFmgISHoliday(TO_CHAR(tpTempPlatPrevDate, 'dd/mm/yyyy'), ipFundId, 'F') THEN
						dbg('sal: INSIDE PRIOR ipFundId' || ipFundId);
						blnHoliday := TRUE;
						spFmgGetPrevWorkDate(tpTempPlatPrevDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempPlatPrevDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 ipFundId --ipEntityId
											,
											 'F' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('sal: I am inside the if cond yippie4 ' || TO_CHAR(tpTempPlatPrevDate, 'dd/mm/yyyy'));
					ELSIF sfFmgISHoliday(TO_CHAR(tpTempPlatPrevDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y') THEN
						dbg('sal: INSIDE PRIOR ipTransactionCurrency' || ipTransactionCurrency);
						blnHoliday := TRUE;
						spFmgGetPrevWorkDate(tpTempPlatPrevDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempPlatPrevDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 ipTransactionCurrency --ipEntityId
											,
											 'Y' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('sal: I am inside the if cond yippie5 ' || TO_CHAR(tpTempPlatPrevDate, 'dd/mm/yyyy'));
					ELSIF sfFmgISHoliday(TO_CHAR(tpTempPlatPrevDate, 'dd/mm/yyyy'), tPlatformValue, 'P') THEN
						dbg('sal: INSIDE PRIOR tPlatformValue' || tPlatformValue);
						blnHoliday := TRUE;
						spFmgGetPrevWorkDate(tpTempPlatPrevDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempPlatPrevDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tPlatformValue --ipEntityId
											,
											 'P' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('sal: I am inside the if cond yippie6 ' || TO_CHAR(tpTempPlatPrevDate, 'dd/mm/yyyy'));
					ELSE
						dbg('sal:yippie 78 ');
						EXIT;
					END IF;
				END LOOP;
				dbg(' SAL tpTempPlatPrevDate ----> ' || tpTempPlatPrevDate || ' and SAL Previous date is PRIOR tPlatformTxnDate: ' ||
					tPlatformTxnDate);
				IF tpTempPlatPrevDate >= tPlatformTxnDate AND blnHoliday THEN
					dbg(' SAL CAME INSIDE  blnHoliday');
					tPlatformSettlementDate := tpTempPlatPrevDate;
				ELSIF tpTempPlatPrevDate < tPlatformTxnDate THEN
					tPlatformSettlementDate := tpTempPlatformDate;
				END IF;
				dbg(' SAL Previous date is PRIOR ----> ' || tPlatformSettlementDate);
			END IF;

			Dbg('tPlatformSettlementDate::::::: ' || tPlatformSettlementDate);
			Dbg('tSysDerivedSettDate::::::: ' || tSysDerivedSettDate);
			Dbg('pkgtransactionbll_h_custom.pkgOverriddenDueDate ->'||pkgtransactionbll_h_custom.pkgOverriddenDueDate);
			If tPlatformSettlementDate != tSysDerivedSettDate Then
				If pkgtransactionbll_h_custom.pkgOverriddenDueDate IS NULL THEN -- Keerthi :: MINT :: NSCC CRF2603 missing code ::  18-Aug-2020 :: changes starts
					pkgtransactionbll_h_custom.pkgOverriddenDueDate := tPlatformSettlementDate;
				END IF;--Keerthi :: MINT :: NSCC CRF2603 missing code ::  18-Aug-2020 ::  changes
				pkgtransactionbll_h_custom.pkgOriginalDueDate := tSysDerivedSettDate;
			End If;
		END IF;

		RETURN tPlatformSettlementDate;
	END sfGetPlatformSettlementDate;
	--Salonee IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Settlement Due Date calculation End

	--ADDED BY TANMAY--DON't touch.
	--FCIS_12.4.0.0.0$HSBCHK_R6 :: Settlement Processing :: Tanmay :: :: Start
	FUNCTION sfGetLegalSettlementDate(	ipSettlementDate IN DATE,
										ipLagBasis       IN SettlementCycleTbl_Custom.PaymentLagBasis%TYPE) RETURN DATE IS
		tLegalSettlementDate 	DATE;
		tpTempLegalDate      	DATE;
		tpTempLegalPrevDate     DATE;
		blnHoliday              BOOLEAN := FALSE;
		tLegalTxnDate        	DATE;

	BEGIN
		Dbg('Inside sfGetLegalSettlementDate:');
		
		IF ipLagBasis='L' THEN
			tLegalTxnDate := pkActualTransactionDate;
			BEGIN
				SELECT nvl(LegalEntity,'XX')
				  Into tpEntityId
				FROM FUNDDEMOGRAPHICSTBL 
				WHERE FundId =	PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID
				and LatestRule<>0;
				IF tpEntityId ='XX' THEN
					tSettlementCalendarExists	:='N';
				ELSE
					tSettlementCalendarExists	:='Y';
				END IF;
			EXCEPTION
			    WHEN NO_DATA_FOUND THEN
                    tSettlementCalendarExists 	:= 'N';
				WHEN OTHERS THEN
					tSettlementCalendarExists 	:= 'N';
								
			END;
		END IF;

		IF tSettlementCalendarExists = 'Y' THEN
			tpTempLegalDate := ipSettlementDate;
			dbg('Legal Entity Holiday Calendar is maintained........' || TO_CHAR(tpTempLegalDate, 'dd/mm/yyyy'));
			/*
            Below Loop will ensure that the Settlement date obtained is neither a Currency holiday
            nor a Fund Holiday nor a NSCC holiday
            */
			dbg('tpTempLegalDate' || tpTempLegalDate);
			IF v_SHR = 'A' THEN
				LOOP
					IF sfFmgISHoliday(TO_CHAR(tpTempLegalDate, 'dd/mm/yyyy'),tFundbaseccy, 'Y')   AND  NVL(tFBCHolApp,'*') = 'Y' THEN
						DBG('This is to ensure that FBC Is selected to take into consideration'||tFBCHolApp);
						spFmgGetNextWorkDate(tpTempLegalDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempLegalDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tFundbaseccy --ipEntityId
											,
											 'Y' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('DATE IS  FBC PART :-----' || TO_CHAR(tpTempLegalDate, 'dd/mm/yyyy'));
					ELSIF sfFmgISHoliday(TO_CHAR(tpTempLegalDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y') THEN
						dbg('INSIDE ipTransactionCurrency' || ipTransactionCurrency);
						spFmgGetNextWorkDate(tpTempLegalDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempLegalDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 ipTransactionCurrency --ipEntityId
											,
											 'Y' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('DATE IS  TBC PART :----- ' || TO_CHAR(tpTempLegalDate, 'dd/mm/yyyy'));
					ELSIF sfFmgISHoliday(TO_CHAR(tpTempLegalDate, 'dd/mm/yyyy'), tpEntityId, 'L') THEN
						DBG('Now for Legal Holiday--->'||tpEntityId);
						spFmgGetNextWorkDate(tpTempLegalDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempLegalDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tPlatformValue --ipEntityId
											,
											 'L' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('Legal Entity Check--->' || TO_CHAR(tpTempLegalDate, 'dd/mm/yyyy'));
					ELSE
						dbg('I will come Out now--->');
						EXIT;
					END IF;
				END LOOP;
				tLegalSettlementDate := tpTempLegalDate;
				dbg('Settlement Due date is when payment lag > 0 ----> ' || tLegalSettlementDate);
			ELSIF v_SHR = 'P' THEN
				dbg(' I AM HERE BEFORE CALL tpTempLegalDate IN PRIOR: ' || tpTempLegalDate || ' tLegalSettlementDate ' ||tLegalSettlementDate);
				/*
                This block will provide the settlement date when holiday rule is "Prior".
                */
				tpTempLegalPrevDate := ipSettlementDate;
				LOOP
					dbg('PRIOR ipFundId' || ipFundId || ' and ipTransactionCurrency' || ipTransactionCurrency);
					IF sfFmgISHoliday(TO_CHAR(tpTempLegalPrevDate, 'dd/mm/yyyy'),tFundbaseccy, 'Y')   AND  NVL(tFBCHolApp,'*') = 'Y' THEN
						blnHoliday := TRUE;
						spFmgGetPrevWorkDate(tpTempLegalPrevDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempLegalPrevDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tFundbaseccy --ipEntityId
											,
											 'Y' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('sal: I am inside the if cond yippie4 ' || TO_CHAR(tpTempLegalPrevDate, 'dd/mm/yyyy'));
					ELSIF sfFmgISHoliday(TO_CHAR(tpTempLegalPrevDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y') THEN
						dbg('sal: INSIDE PRIOR ipTransactionCurrency' || ipTransactionCurrency);
						blnHoliday := TRUE;
						spFmgGetPrevWorkDate(tpTempLegalPrevDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempLegalPrevDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 ipTransactionCurrency --ipEntityId
											,
											 'Y' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('sal: I am inside the if cond yippie5 ' || TO_CHAR(tpTempLegalPrevDate, 'dd/mm/yyyy'));
					ELSIF sfFmgISHoliday(TO_CHAR(tpTempLegalPrevDate, 'dd/mm/yyyy'), tPlatformValue, 'P') THEN
						dbg('sal: INSIDE PRIOR tPlatformValue' || tPlatformValue);
						blnHoliday := TRUE;
						spFmgGetPrevWorkDate(tpTempLegalPrevDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempLegalPrevDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tPlatformValue --ipEntityId
											,
											 'P' --ipEntityType
											 );
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						dbg('sal: I am inside the if cond yippie6 ' || TO_CHAR(tpTempLegalPrevDate, 'dd/mm/yyyy'));
					ELSE
						dbg('sal:yippie 78 ');
						EXIT;
					END IF;
				END LOOP;
				dbg(' SAL tpTempLegalPrevDate ----> ' || tpTempLegalPrevDate || ' and SAL Previous date is PRIOR tLegalTxnDate: ' ||
					tLegalTxnDate);
				IF tpTempLegalPrevDate >= tLegalTxnDate AND blnHoliday THEN
					dbg(' SAL CAME INSIDE  blnHoliday');
					tLegalSettlementDate := tpTempLegalPrevDate;
				ELSIF tpTempLegalPrevDate < tLegalTxnDate THEN
					tLegalSettlementDate := tpTempLegalDate;
				END IF;
				dbg(' SAL Previous date is PRIOR ----> ' || tLegalSettlementDate);
			END IF;

			Dbg('tLegalSettlementDate::::::: ' || tLegalSettlementDate);
			Dbg('tSysDerivedSettDate::::::: ' || tSysDerivedSettDate);
			
		END IF;

		RETURN tLegalSettlementDate;
	END sfGetLegalSettlementDate;
	--FCIS_12.4.0.0.0$HSBCHK_R6 :: Settlement Processing :: Tanmay :: :: END

	FUNCTION sfGetSettlementDate(ipTxnDate        IN ConsolidatedTxnTbl.TransactionDate%TYPE,
								 ipSTFreq         IN SettlementCycleTbl_Custom.SettlementFrequency%TYPE,
								 ipSTDay          IN SettlementCycleTbl_Custom.SettlementDay%TYPE,
								 ipPaymentLag     IN SettlementCycleTbl_Custom.PayMentLag%TYPE,
								 ipLagBasis       IN SettlementCycleTbl_Custom.PaymentLagBasis%TYPE,
								 opStartDate      OUT DATE,
								 opEndDate        OUT DATE,
								 opSettlementDate OUT DATE,
								 opErrorCode      OUT spResultTbl.ErrorCode%TYPE,
								 opErrorNumber    OUT spResultTbl.ErrorNumber%TYPE,
								 opErrorMessage   OUT spResultTbl.Description%TYPE) RETURN BOOLEAN IS

		tpPaymentLag SettlementCycleTbl_Custom.PayMentLag%TYPE := ipPaymentLag;
		tpLagBasis   SettlementCycleTbl_Custom.PaymentLagBasis%TYPE := ipLagBasis;
		tpSTFreq     SettlementCycleTbl_Custom.SettlementFrequency%TYPE := ipSTFreq;
		tpSTDay      SettlementCycleTbl_Custom.SettlementDay%TYPE := ipSTDay;

		--Gothandaraman Starts Retro Changes on 05-10-2004 For FCIS5.9 - Done by Prathish@AFS-UAT5.5/183
		tCount NUMBER := 0;
		--Gothandaraman Ends Retro Changes on 05-10-2004 For FCIS5.9 - Done by Prathish@AFS-UAT5.5/183
		/*
        tpEntityID          HolidayTbl.EntityID%TYPE;
        tpEntityType        HolidayTbl.EntityType%TYPE;
        */

		tpSettlementDate DATE;
		tpTempDate       DATE;
		tpStartDate      DATE;
		tpEndDate        DATE;
	
		tpErrorCode          spResultTbl.ErrorCode%TYPE;
		tpErrorNumber        spResultTbl.ErrorNumber%TYPE;
		tpErrorMessage       spResultTbl.Description%TYPE;
		OrigTPSettlementDate DATE;
		tpEntityIDTemp       HolidayTbl.EntityID%TYPE;
		tpEntityTypeTemp     HolidayTbl.EntityType%TYPE;
		blnHoliday           BOOLEAN := FALSE;
		
		--Tarun@HSBC UAT/377 Changes 21-Jun-2018 Start
		t_TempWorkingDate	ConsolidatedTxnTbl.TransactionDate%TYPE;
		tWorkingDayCount 	Number := 0;
		--Tarun@HSBC UAT/377 Changes 21-Jun-2018 End
		
	BEGIN

		Dbg('SP At start of sfGetSettlementDate');
		--call the datefrequeny proc IF tSTFreq is available
		newTxnDate := ipTxnDate; --FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 18-Apr-2011
		dbg(' Getting Settlement date for TxnDate ' || ipTxnDate);

		--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR1 SFR#19 Salonee :: 11-Apr-2011 :: Start
		IF (ipTransactionType = '02' OR ipTransactionType = '03') THEN
			BEGIN
				SELECT A.SettlementHolidayRule
				  INTO v_SHR
				  FROM TxnProcessingRulesTbl_Custom A, FundDemoGraphicsTbl B
				 WHERE A.FundID = B.FundID
				   AND A.FundID = ipFundID
				   AND A.TransactionType = ipTransactionType
					  --AND     A.AUTHTYPE             = 'A'
				   --AND B.RuleEffectiveDate <= ipTransactionDate
				   AND B.RuleEffectiveDate <= pkActualTransactionDate
				   AND B.LatestRule <> 0
					  --  Ajay @ IFS-ORA138 : FCIS6.5.0.9.0HSBCHK : ITR1 : SFR#25 on 11-Apr-2011 Start
				   AND A.RuleEffectiveDate = (SELECT RuleEffectiveDate
												FROM FundDemographicsTbl
											   WHERE FundID = ipFundID
												 AND LatestRule <> 0)
				--  Ajay @ IFS-ORA138 : FCIS6.5.0.9.0HSBCHK : ITR1 : SFR#25 on 11-Apr-2011 End
				;
			EXCEPTION
				-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 Start
				--WHEN NO_DATA_FOUND THEN
				WHEN NO_DATA_FOUND THEN
                     v_SHR := NULL;	
					 
				WHEN OTHERS THEN
					-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 End
					v_SHR := NULL;
							
			END;
			IF V_SHR IS NULL THEN
				V_SHR := 'A';
			END IF;
			dbg('Settlement holiday rule is ----> ' || V_SHR);
		END IF;
		--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR1 SFR#19 Salonee :: 11-Apr-2011 :: End

		IF ipSTFreq IS NOT NULL THEN
			spGetDateForFrequency(ipTxnDate --ipAppDate
								 ,
								  tpSTFreq --ipFrequency
								 ,
								  tpSTDay --ipNoOfDays
								  --AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 Start)
								  --,'S'                                            --ipCalendarbasis
								  --,'SYSTEM'                                        --ipEntityID
								 ,
								  'Y',
								  ipTransactionCurrency,
								  ipModuleID --ipModuleID
								 ,
								  tpSettlementDate --opEffectiveDate
								 ,
								  opStartDate --opStartPeriod
								 ,
								  opEndDate --opEndPeriod
								 ,
								  opErrorCode --opErrorCode
								 ,
								  opErrorMessage --opErrorMessage
								 ,
								  opErrorNumber --opErrorNumber
								  );

			--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 Start)
			--IF tErrorCode <> 'I_SUCCESS' THEN
			IF tErrorCode <> 'I-SUCCESS' THEN
				--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 End)
				RETURN FALSE;
			END IF;

			--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 Start)
			--As Currency is passed as parameter above this check is not required
			/**
			IF sfFmgISHoliday(TO_CHAR(tpSettlementDate,'dd/mm/yyyy'),ipTransactionCurrency,'Y') THEN
				--get next

				dbg(' Currency holiday for ' || ipTransactionCurrency);

				spFmgGetNextWorkDate (  tpSettlementDate                                    --ipCurrentDate
									,   1                                                   --ipNumberOfDays
									,   tpTempDate                                          --opNextWorkingDate
									,   opErrorCode                                         --opErrorCode
									,   opErrorMessage                                      --opErrorMsg
									,   ipModuleID                                          --ipModuleID
									,   ipTransactionCurrency                               --ipEntityId
									,   'Y'                                                 --ipEntityType
				 )  ;

				IF opErrorCode <> 'I-SUCCESS' THEN
					RAISE ExitExcep;
				END IF;

				tpSettlementDate := tpTempDate;
				dbg(' Next currency working date is  ' || tpSettlementDate);

			END IF;
			**/
			--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 End)

			dbg(' Final settlement date base on S.Frequency ' || tpSettlementDate);
			opSettlementDate := tpSettlementDate;

		ELSE
			Dbg('tpPaymentLag--->'||tpPaymentLag);
			Dbg('tpLagBasis--->'||tpLagBasis);
			--Pankaj R5 Start
			/*
		   IF NVL(tSettlementMethod,'*') = 'M' AND ipTransactionType = '02' AND ipRefType <> 'PS' THEN

            SELECT MaxClearingPeriod INTO tMaxClearingPeriod FROM ModeOfPaymentTbl WHERE SubPaymentMode = ipSubPaymentMode;

             opSettlementDate := ipTxnDate + tMaxClearingPeriod;

             dbg('111111111 opSettlementDate---->' || opSettlementDate);

			  spFmgGetCalendarDetails(opSettlementDate,
						  1,
						  1,
						  ipModuleId,
						  opHoliday,
						  opPrevWorkingDate,
						  opNextWorkingDate,
						  opErrorCode,
						  opErrorMessage,
						  ipTransactionCurrency,
						  'Y');

			  IF opErrorCode <> 'I-SUCCESS' THEN
				RETURN FALSE;
			  ELSIF opHoliday <> 0 THEN
				dbg('Settlement Date should be TBC working day');
				opSettlementDate := opNextWorkingDate;
			  END IF;

            If NVL(tFBCHolApp,'*') = 'Y' then

			  Select f.fundbasecurrency into tFundbaseccy From  Funddemographicstbl f
			  where f.fundid = ipFundID
				and f.latestrule <> 0;

             If tFundbaseccy <> ipTransactionCurrency then

              dbg('111111111 opSettlementDate---->' || opSettlementDate);
              spFmgGetCalendarDetails(opSettlementDate,
                          1,
                          1,
                          ipModuleId,
                          opHoliday,
                          opPrevWorkingDate,
                          opNextWorkingDate,
                          opErrorCode,
                          opErrorMessage,
                          tFundbaseccy,
                          'Y');

              IF opErrorCode <> 'I-SUCCESS' THEN
                RETURN FALSE;
              ELSIF opHoliday <> 0 THEN
				dbg('Settlement Date should be TBC working day');
				dbg('v_SHR---->' || v_SHR);

				IF NVL(v_SHR, '~') <> 'P' THEN
				opSettlementDate := opNextWorkingDate;
				ELSE
				opSettlementDate := opPrevWorkingDate;
				End If;
              END IF;

			  IF NVL(tFBCHolApp,'*') = 'Y' THEN

				SELECT f.fundbasecurrency
				INTO tFundbaseccy
				FROM Funddemographicstbl f
				WHERE f.fundid    = ipFundID
				AND f.latestrule <> 0;

				IF tFundbaseccy  <> ipTransactionCurrency THEN

					dbg('111111111 opSettlementDate---->' || opSettlementDate);
					spFmgGetCalendarDetails(opSettlementDate, 1, 1, ipModuleId, opHoliday, opPrevWorkingDate, opNextWorkingDate, opErrorCode, opErrorMessage, tFundbaseccy, 'Y');

					dbg('opHoliday---->' || opHoliday);

					IF opErrorCode <> 'I-SUCCESS' THEN
						RAISE ExitExcep;
					ELSIF opHoliday <> 0 THEN
						dbg('Settlement Date should be FBC currency working day');
						dbg('v_SHR---->' || v_SHR);

						IF NVL(v_SHR, '~') <> 'P' THEN
						opSettlementDate := opNextWorkingDate;
						ELSE
						opSettlementDate := opPrevWorkingDate;
						End If;
					End If;

                End If;
               End If;
             End If;
			end if;


				  tpSettlementDate := opSettlementDate;
			  dbg('opSettlementDate---->' || opSettlementDate);
			  dbg('tpSettlementDate---->' || tpSettlementDate);
			*/
			DBG('tSwichLagMaintanceExist---->'||tSwichLagMaintanceExist);
			DBG('tpPaymentLag------>'||tpPaymentLag);
			--FCIS_12.4.0.0.0$HSBCHK_R9 (2243- Negative payment lag change) :: SAGAR :: to skip negative payment lag check - 13:Dec:2018 -- START
            --IF tppaymentlag >= 0 OR ( tswichlagmaintanceexist = 'Y' AND tppaymentlag < 0 ) THEN --FCIS_12.4.0.0.0$HSBCHK_R5 :: PRE_ITR :: #654 ::Tanmay:: 27-DEC-17 :: CODE ADDED TO ALLOW NEGATIVE LAG.
			IF tppaymentlag >= 0 OR ( tswichlagmaintanceexist = 'Y' AND tppaymentlag < 0 ) OR tnegativepaymentlag = 'Y' THEN
			--FCIS_12.4.0.0.0$HSBCHK_R9 (2243- Negative payment lag change) :: SAGAR :: to skip negative payment lag check - 13:Dec:2018 -- END
			--elsIF tpPaymentLag > 0 THEN
			--Pankaj R5 End
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #609 :: Joseph R K :: 20-June-16 :: Start
				Dbg('ipSubPaymentMode---->'||ipSubPaymentMode);
				--Added below check because for "cash" and "against payment" modes of payment, settlement date should be transaction date only
				--FCIS_12.3.0.0.0$HSBCHK_R3 :: IUT1 :: #120 :: Sumit kumar:: 28-feb-17 :: Start
				Dbg('ipRefType'           ||ipRefType);
				Dbg('ipTransactionType'   ||ipTransactionType);
				IF ipRefType <> 'RE' AND ipTransactionType = '02' THEN
					IF ipSubPaymentMode IN ('C','F') THEN
						tpPaymentLag := 0;
					END IF;
				END IF ;
				--FCIS_12.3.0.0.0$HSBCHK_R3 :: IUT1 :: #120 :: Sumit kumar:: 28-feb-17 :: End
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #609 :: Joseph R K :: 20-June-16 :: End
				-- this is the case of payment lag
				IF tpLagBasis = 'C' THEN
					--this is actual calendar
					tpSettlementDate := ipTxnDate + tpPaymentLag;
				ELSE
					IF tpLagBasis = 'S' THEN
						tpEntityID   := 'SYSTEM';
						tpEntityType := 'S';
					ELSIF tpLagBasis = 'F' THEN
						tpEntityID   := ipFundID;
						tpEntityType := 'F';
					ELSIF tpLagBasis = 'Y' THEN
						tpEntityID   := ipTransactionCurrency;
						tpEntityType := 'Y';
					ELSIF tpLagBasis = 'M' THEN --AMC Calendar
						tpEntityID   := tAMCID;
						tpEntityType := 'M';
					END IF;

					--GET NEXT WORK DATE CALL based on the lag basis
					--tSettlementDate
					Dbg('tpSettlementDate--->'||tpSettlementDate);
					dbg('tpLagBasis ----> ' || tpLagBasis);
					dbg(' - Date Txn Date ----> ' || ipTxnDate);
					dbg(' tp Payment /lag ----> ' || tpPaymentLag);
					--Tarun@HSBC UAT/377 Changes 21-Jun-2018 Start
					--Changes done to Handle FBCHolidayApp Y BankStreet, Common working days for AMC and FBC to be calculated for LAG
					Dbg('tFBCHolApp:: '||tFBCHolApp);
					--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- START						
					--IF NVL(tFBCHolApp,'*') = 'Y' and ipTransactionType in ('03','02') AND NVL(tpPaymentLag,0) >= 0 And tpLagBasis = 'M' THEN
					IF NVL(tFBCHolApp,'*') = 'Y' and ipTransactionType in ('03','02') AND NVL(tpPaymentLag,0) >= 0 And tpLagBasis in ('M','F') THEN
					DBG('ARKADEEP HITS THE 1ST CHANGE HERE-->');
					--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS						
						DBG('Inside for FBC Calendar App for: '||ipFundID );
						Begin
						  Select f.fundbasecurrency 
							into tFundbaseccy 
						  From  Funddemographicstbl f
						  where f.fundid = ipFundID
						  And f.latestrule <> 0;
						Exception
						  WHEN NO_DATA_FOUND THEN
						  tFundbaseccy :='';
						  When Others Then
						  tFundbaseccy :='';
						  
						End;
						DBG('tFundbaseccy:: '||tFundbaseccy);
          
						t_TempWorkingDate := ipTxnDate;
						tWorkingDayCount := 0;
								
						If NVL(tpPaymentLag,0) > 0 Then
						DBG('OFSHK1 Get combined working days for AMC and FBC');
						
							Loop 
								spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
								,1 --ipNumberOfDays
								,t_TempWorkingDate --opNextWorkingDate
								,opErrorCode --opErrorCode
								,opErrorMessage --opErrorMsg
								,ipModuleID --ipModuleID
								,tpEntityID --ipEntityId
								,tpEntityType --ipEntityType
								);
								
								IF opErrorCode <> 'I-SUCCESS' THEN
									RAISE ExitExcep;
								END IF;
								
								If sfFmgISHoliday(TO_CHAR(t_TempWorkingDate, 'dd/mm/yyyy'),tFundbaseccy, 'Y') Then
									DBG('It is FBC Holiday '||t_TempWorkingDate||' for FBC: '||tFundbaseccy);
								Else
									tWorkingDayCount := tWorkingDayCount+1;
								End If;

							Exit When tpPaymentLag = tWorkingDayCount;
							End Loop;
						End If;
						DBG('t_TempWorkingDate:: '||t_TempWorkingDate);
              
						  new_Count :=0;
						  tpEntityIDTemp:='';
						  tpEntityTypeTemp :='';
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- STARTS
						IF ipTransactionCurrency <> tFundbaseccy AND NVL(tTBCHolApp,'*') = 'N' THEN
						  	DBG('Skipping Transaction Currency Check as TransactionCurrency <> tFundbaseccy and TBCHolApp is N');
						-----ARKADEEP CHANGES 11/12/2019 STARTS----
						ELSIF v_SHR = 'P' THEN
							DBG('Skipping Transaction Currency Check as will be recalculating in the prior section if holiday or not 1');
						-----ARKADEEP CHANGES 11/12/2019 ENDS----
						ELSE
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS
						  WHILE new_Count <= 2
						  LOOP
							IF new_Count = 0 THEN
							  tpEntityIDTemp   := ipTransactionCurrency;
							  tpEntityTypeTemp := 'Y';
							ELSIF new_Count = 1 THEN
							  tpEntityIDTemp   := NVL(tFundbaseccy, '~');
							  tpEntityTypeTemp := 'Y';
							ELSIF new_Count = 2 THEN
								tpEntityIDTemp   := tpEntityID;
								tpEntityTypeTemp := tpEntityType;
							END IF;
								
							IF NVL(tpEntityIDTemp, '~') <> '~' AND sfFmgISHoliday(TO_CHAR(t_TempWorkingDate, 'dd/mm/yyyy'), tpEntityIDTemp, tpEntityTypeTemp) THEN
							  dbg('Holiday for>> ' || tpEntityIDTemp||' :Date: '||t_TempWorkingDate);
							  spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
										,1 --ipNumberOfDays
										,t_TempWorkingDate --opNextWorkingDate
										,opErrorCode --opErrorCode
										,opErrorMessage --opErrorMsg
										,ipModuleID --ipModuleID
										,tpEntityIDTemp --ipEntityId
										,tpEntityTypeTemp --ipEntityType
										 );
							  new_Count := -1;
							  IF opErrorCode <> 'I-SUCCESS' THEN
								RAISE ExitExcep;
							  END IF;
							END IF;
							new_Count := new_Count + 1;
						  END LOOP;
						 END IF;
						  new_Count :=0;
						  tpEntityIDTemp:='';
						  tpEntityTypeTemp :='';
              
							tpSettlementDate := t_TempWorkingDate;
							tpTempDate := tpSettlementDate;
					--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- STARTS
					ELSIF NVL(tFBCHolApp,'*') = 'O' and ipTransactionType in ('03','02') AND NVL(tpPaymentLag,0) >= 0 And tpLagBasis in ('M','F') THEN
						DBG('ARKADEEP HITS THE 2ND CHANGE HERE-->');
						Begin
						  Select f.fundbasecurrency 
							into tFundbaseccy 
						  From  Funddemographicstbl f
						  where f.fundid = ipFundID
						  And f.latestrule <> 0;
						Exception
						  WHEN NO_DATA_FOUND THEN
						  tFundbaseccy :='';
						  When Others Then
						  tFundbaseccy :='';
						  
						End;
						DBG('tFundbaseccy:: '||tFundbaseccy);
   						t_TempWorkingDate := ipTxnDate;
								
						If NVL(tpPaymentLag,0) > 0 Then
						DBG('OFSHK2 Get combined working days for AMC and FBC');
								spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
								,tpPaymentLag --ipNumberOfDays
								,t_TempWorkingDate --opNextWorkingDate
								,opErrorCode --opErrorCode
								,opErrorMessage --opErrorMsg
								,ipModuleID --ipModuleID
								,tpEntityID --ipEntityId
								,tpEntityType --ipEntityType
								);
								
								IF opErrorCode <> 'I-SUCCESS' THEN
									RAISE ExitExcep;
								END IF;
							-----Arkadeep changes starts 14/11/2017 starts---
							/*
							WHILE sfFmgISHoliday(TO_CHAR(t_TempWorkingDate, 'dd/mm/yyyy'),tFundbaseccy, 'Y') LOOP
								spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
								,1 --ipNumberOfDays
								,t_TempWorkingDate --opNextWorkingDate
								,opErrorCode --opErrorCode
								,opErrorMessage --opErrorMsg
								,ipModuleID --ipModuleID
								,tpEntityID --ipEntityId
								,tpEntityType --ipEntityType
								);
							END LOOP;
							*/
							-----Arkadeep changes starts 14/11/2017 ENDS---
						End If;
						DBG('t_TempWorkingDate:: '||t_TempWorkingDate);
              
						  new_Count :=0;
						  tpEntityIDTemp:='';
						  tpEntityTypeTemp :='';
						-----Arkadeep changes starts 14/11/2017 starts---
						IF v_SHR <> 'P' THEN
							WHILE sfFmgISHoliday(TO_CHAR(t_TempWorkingDate, 'dd/mm/yyyy'),tFundbaseccy, 'Y') LOOP
									spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
									,1 --ipNumberOfDays
									,t_TempWorkingDate --opNextWorkingDate
									,opErrorCode --opErrorCode
									,opErrorMessage --opErrorMsg
									,ipModuleID --ipModuleID
									,tpEntityID --ipEntityId
									,tpEntityType --ipEntityType
									);
							END LOOP;  
						END IF;
						-----Arkadeep changes starts 14/11/2017 ENDS---
						IF ipTransactionCurrency <> tFundbaseccy AND NVL(tTBCHolApp,'*') = 'N' THEN
						  	DBG('Skipping Transaction Currency Check as TransactionCurrency <> tFundbaseccy and TBCHolApp is N');
						-----ARKADEEP CHANGES 11/12/2019 STARTS----
						ELSIF v_SHR = 'P' THEN
							DBG('Skipping Transaction Currency Check as will be recalculating in the prior section if holiday or not 2');
						-----ARKADEEP CHANGES 11/12/2019 ENDS----
						ELSE
						  WHILE new_Count <= 2
						  LOOP
							IF new_Count = 0 THEN
							  tpEntityIDTemp   := ipTransactionCurrency;
							  tpEntityTypeTemp := 'Y';
							ELSIF new_Count = 1 THEN
							  tpEntityIDTemp   := NVL(tFundbaseccy, '~');
							  tpEntityTypeTemp := 'Y';
							ELSIF new_Count = 2 THEN
								tpEntityIDTemp   := tpEntityID;
								tpEntityTypeTemp := tpEntityType;
							END IF;
								
							IF NVL(tpEntityIDTemp, '~') <> '~' AND sfFmgISHoliday(TO_CHAR(t_TempWorkingDate, 'dd/mm/yyyy'), tpEntityIDTemp, tpEntityTypeTemp) THEN
							  dbg('Holiday for>> ' || tpEntityIDTemp||' :Date: '||t_TempWorkingDate);
							  spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
										,1 --ipNumberOfDays
										,t_TempWorkingDate --opNextWorkingDate
										,opErrorCode --opErrorCode
										,opErrorMessage --opErrorMsg
										,ipModuleID --ipModuleID
										,tpEntityIDTemp --ipEntityId
										,tpEntityTypeTemp --ipEntityType
										 );
							  new_Count := -1;
							  IF opErrorCode <> 'I-SUCCESS' THEN
								RAISE ExitExcep;
							  END IF;
							END IF;
							new_Count := new_Count + 1;
						  END LOOP;
						 END IF;
						  new_Count :=0;
						  tpEntityIDTemp:='';
						  tpEntityTypeTemp :='';
              
							tpSettlementDate := t_TempWorkingDate;
							tpTempDate := tpSettlementDate;					
					
					--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS
					-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 Start
					--IF tpLagBasis <> 'Y' OR (tpLagBasis = 'Y' AND tPayLagCurr IS NULL) THEN
					--IF (tpLagBasis <> 'Y' OR (tpLagBasis = 'Y' AND tPayLagCurr IS NULL)) And (tpPaymentLag > 0  OR (tSwichLagMaintanceExist='Y' and tpPaymentLag<0))THEN --FCIS_12.4.0.0.0$HSBCHK_R5 :: PRE_ITR :: #654 ::Tanmay:: 27-DEC-17 :: CODE ADDED TO ALLOW NEGATIVE LAG.
					--FCIS_12.4.0.0.0$HSBCHK_R9 (2243- Negative payment lag change) :: SAGAR :: to skip negative payment lag check - 13:Dec:2018 -- START
					--ELSIF ( tplagbasis <> 'Y' OR ( tplagbasis = 'Y' AND tpaylagcurr IS NULL ) ) AND ( tppaymentlag > 0 OR ( tswichlagmaintanceexist
                    --= 'Y' AND tppaymentlag < 0 )) THEN --FCIS_12.4.0.0.0$HSBCHK_R5 :: PRE_ITR :: #654 ::Tanmay:: 27-DEC-17 :: CODE ADDED TO ALLOW NEGATIVE LAG.
					ELSIF ( tplagbasis <> 'Y' OR ( tplagbasis = 'Y' AND tpaylagcurr IS NULL ) ) AND ( tppaymentlag > 0 OR ( tswichlagmaintanceexist
                    = 'Y' AND tppaymentlag < 0 ) OR tnegativepaymentlag = 'Y' ) THEN
					--FCIS_12.4.0.0.0$HSBCHK_R9 (2243- Negative payment lag change) :: SAGAR :: to skip negative payment lag check - 13:Dec:2018 -- END
					--Tarun@HSBC UAT/377 Changes 21-Jun-2018 End
						-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 End
                        dbg('tnegativepaymentlag ***** ' || tnegativepaymentlag);
						DBG('WHY IS IT NOT COMING IN????');
						 --FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- START						
						DBG('ARKADEEP HITS THE 3RD CHANGE HERE-->');
						Begin
						  Select f.fundbasecurrency 
							into tFundbaseccy 
						  From  Funddemographicstbl f
						  where f.fundid = ipFundID
						  And f.latestrule <> 0;
						Exception
						  WHEN NO_DATA_FOUND THEN
						  tFundbaseccy :='';
						  When Others Then
						  tFundbaseccy :='';
						End;
						DBG('tFundbaseccy	------> '||tFundbaseccy);
						DBG('tplagbasis --->'||tplagbasis);
						DBG('tpEntityID----->'||tpEntityID);
						DBG('tpEntityType----->'||tpEntityType);
						DBG('ipTransactionCurrency ---->'|| ipTransactionCurrency);
						DBG('tFundbaseccy		  -----> '||tFundbaseccy); 
						
					  	IF NVL(tTBCHolApp,'*') ='N' AND  NVL(tFBCHolApp,'*') ='Y' AND ipTransactionCurrency <> tFundbaseccy And tpLagBasis in ('M','F')  THEN
							DBG('ARKADEEP HITS THE 3RD CHANGE HERE 1ST condition-->');
							DBG('Inside tTBCHolApp is N for ipTransactionCurrency');
							DBG('tpSettlementDate ---->'||tpSettlementDate);
							t_TempWorkingDate := ipTxnDate;
								tWorkingDayCount := 0;
										
								If NVL(tpPaymentLag,0) > 0 Then
								DBG('OFSHK3 Get combined working days for AMC and FBC');
								
								Loop 
									spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
										,1 --ipNumberOfDays
										,t_TempWorkingDate --opNextWorkingDate
										,opErrorCode --opErrorCode
										,opErrorMessage --opErrorMsg
										,ipModuleID --ipModuleID
										,tpEntityID --ipEntityId
										,tpEntityType --ipEntityType
										);
										
										IF opErrorCode <> 'I-SUCCESS' THEN
											RAISE ExitExcep;
										END IF;
										
										If sfFmgISHoliday(TO_CHAR(t_TempWorkingDate, 'dd/mm/yyyy'),tFundbaseccy, 'Y') Then
											DBG('It is FBC Holiday '||t_TempWorkingDate||' for FBC: '||tFundbaseccy);
										Else
											tWorkingDayCount := tWorkingDayCount+1;
										End If;
		
									Exit When tpPaymentLag = tWorkingDayCount;
									End Loop;
								End If;
								tpSettlementDate:=t_TempWorkingDate;
								tpTempDate := tpSettlementDate;
						ELSIF NVL(tTBCHolApp,'*') ='Y' AND  NVL(tFBCHolApp,'*') ='N' AND ipTransactionCurrency <> tFundbaseccy And tpLagBasis in ('M','F') THEN 
							DBG('ARKADEEP HITS THE 3RD CHANGE HERE 2ND condition-->');
							spFmgGetNextWorkDate(ipTxnDate --ipCurrentDate
												,
												tpPaymentLag --ipNumberOfDays
												,
												t_TempWorkingDate --opNextWorkingDate
												,
												opErrorCode --opErrorCode
												,
												opErrorMessage --opErrorMsg
												,
												ipModuleID --ipModuleID
												,
												tpEntityID --ipEntityId
												,
												tpEntityType --ipEntityType
												);
							-----ARKADEEP CHANGES 13/11/2019 ENDS----	
							IF v_SHR = 'P' THEN
							DBG('Skipping Transaction Currency Check as will be recalculating in the prior section if holiday or not 1');
							ELSE
							-----ARKADEEP CHANGES 13/11/2019 ENDS----
								WHILE sfFmgISHoliday(TO_CHAR(t_TempWorkingDate, 'dd/mm/yyyy'),ipTransactionCurrency, 'Y') LOOP
									spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
														,
														1 --ipNumberOfDays
														,
														t_TempWorkingDate --opNextWorkingDate
														,
														opErrorCode --opErrorCode
														,
														opErrorMessage --opErrorMsg
														,
														ipModuleID --ipModuleID
														,
														tpEntityID --ipEntityId
														,
														tpEntityType --ipEntityType
														);
								END LOOP;
							-----ARKADEEP CHANGES 13/11/2019 ENDS----
							END IF;
							-----ARKADEEP CHANGES 13/11/2019 ENDS----
							tpSettlementDate:=t_TempWorkingDate;
							tpTempDate := tpSettlementDate;
						ELSIF NVL(tTBCHolApp,'*') ='Y' AND  NVL(tFBCHolApp,'*') ='Y' AND ipTransactionCurrency <> tFundbaseccy And tpLagBasis in ('M','F') THEN 
						  		DBG('ARKADEEP HITS THE 3RD CHANGE HERE 3RD condition-->');
								t_TempWorkingDate := ipTxnDate;
								tWorkingDayCount := 0;
										
								If NVL(tpPaymentLag,0) > 0 Then
								DBG('OFSHK4 Get combined working days for AMC and FBC');
								
								Loop 
									spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
										,1 --ipNumberOfDays
										,t_TempWorkingDate --opNextWorkingDate
										,opErrorCode --opErrorCode
										,opErrorMessage --opErrorMsg
										,ipModuleID --ipModuleID
										,tpEntityID --ipEntityId
										,tpEntityType --ipEntityType
										);
										
										IF opErrorCode <> 'I-SUCCESS' THEN
											RAISE ExitExcep;
										END IF;
										
										If sfFmgISHoliday(TO_CHAR(t_TempWorkingDate, 'dd/mm/yyyy'),tFundbaseccy, 'Y') Then
											DBG('It is FBC Holiday '||t_TempWorkingDate||' for FBC: '||tFundbaseccy);
										Else
											tWorkingDayCount := tWorkingDayCount+1;
										End If;
		
									Exit When tpPaymentLag = tWorkingDayCount;
									End Loop;
								End If;
								DBG('t_TempWorkingDate:: '||t_TempWorkingDate);
								new_Count :=0;
								tpEntityIDTemp:='';
								tpEntityTypeTemp :='';
								WHILE new_Count <= 2
								LOOP
									--ARKADEEP CHANGES 13/11/2019 STARTS--
									/*
									IF new_Count = 0 THEN
									*/
									IF new_Count = 0 AND v_SHR <> 'P' THEN 
									--ARKADEEP CHANGES 13/11/2019 ENDS--
									tpEntityIDTemp   := ipTransactionCurrency;
									tpEntityTypeTemp := 'Y';
									ELSIF new_Count = 1 THEN
									tpEntityIDTemp   := NVL(tFundbaseccy, '~');
									tpEntityTypeTemp := 'Y';
									ELSIF new_Count = 2 THEN
										tpEntityIDTemp   := tpEntityID;
										tpEntityTypeTemp := tpEntityType;
									END IF;
										
									IF NVL(tpEntityIDTemp, '~') <> '~' AND sfFmgISHoliday(TO_CHAR(t_TempWorkingDate, 'dd/mm/yyyy'), tpEntityIDTemp, tpEntityTypeTemp) THEN
										dbg('Holiday for>> ' || tpEntityIDTemp||' :Date: '||t_TempWorkingDate);
										spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
													,1 --ipNumberOfDays
													,t_TempWorkingDate --opNextWorkingDate
													,opErrorCode --opErrorCode
													,opErrorMessage --opErrorMsg
													,ipModuleID --ipModuleID
													,tpEntityIDTemp --ipEntityId
													,tpEntityTypeTemp --ipEntityType
													);
										new_Count := -1;
										IF opErrorCode <> 'I-SUCCESS' THEN
											RAISE ExitExcep;
										END IF;
									END IF;
									new_Count := new_Count + 1;
								END LOOP;
								tpSettlementDate:=t_TempWorkingDate;
								new_Count :=0;
								tpEntityIDTemp:='';
								tpEntityTypeTemp :='';
								DBG('tpSettlementDate:: '||tpSettlementDate);
								tpTempDate := tpSettlementDate;
						ELSIF NVL(tTBCHolApp,'*') ='Y' AND  NVL(tFBCHolApp,'*') ='O' AND ipTransactionCurrency <> tFundbaseccy And tpLagBasis in ('M','F') THEN
							DBG('ARKADEEP HITS THE 3RD CHANGE HERE 4TH condition-->');
							spFmgGetNextWorkDate(ipTxnDate --ipCurrentDate
											,
											 tpPaymentLag --ipNumberOfDays
											,
											 tpSettlementDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tpEntityID --ipEntityId
											,
											 tpEntityType --ipEntityType
											 );
							
							DBG('tpSettlementDate:: '||tpSettlementDate);
								new_Count :=0;
								tpEntityIDTemp:='';
								tpEntityTypeTemp :='';
								tpTempDate := tpSettlementDate;
							-----ARKADEEP CHANGES 13/11/2019 ENDS----	
							IF v_SHR = 'P' THEN
							DBG('Skipping Transaction Currency AND Fund Currency Check as will be recalculating in the prior section if holiday or not 1');
							ELSE
							-----ARKADEEP CHANGES 13/11/2019 ENDS----
							WHILE new_Count <= 2
								LOOP
									IF new_Count = 0 THEN
									tpEntityIDTemp   := ipTransactionCurrency;
									tpEntityTypeTemp := 'Y';
									ELSIF new_Count = 1 THEN
									tpEntityIDTemp   := NVL(tFundbaseccy, '~');
									tpEntityTypeTemp := 'Y';
									ELSIF new_Count = 2 THEN
										tpEntityIDTemp   := tpEntityID;
										tpEntityTypeTemp := tpEntityType;
									END IF;
										
									IF NVL(tpEntityIDTemp, '~') <> '~' AND sfFmgISHoliday(TO_CHAR(tpSettlementDate, 'dd/mm/yyyy'), tpEntityIDTemp, tpEntityTypeTemp) THEN
										dbg('Holiday for>> ' || tpEntityIDTemp||' :Date: '||tpSettlementDate);
										spFmgGetNextWorkDate(tpSettlementDate --ipCurrentDate
													,1 --ipNumberOfDays
													,tpSettlementDate --opNextWorkingDate
													,opErrorCode --opErrorCode
													,opErrorMessage --opErrorMsg
													,ipModuleID --ipModuleID
													,tpEntityIDTemp --ipEntityId
													,tpEntityTypeTemp --ipEntityType
													);
										new_Count := -1;
										IF opErrorCode <> 'I-SUCCESS' THEN
											RAISE ExitExcep;
										END IF;
									END IF;
									new_Count := new_Count + 1;
								END LOOP;
								DBG('tpSettlementDate:: '||tpSettlementDate);	
								new_Count :=0;
								tpEntityIDTemp:='';
								tpEntityTypeTemp :='';
								tpTempDate := tpSettlementDate;
							-----ARKADEEP CHANGES 13/11/2019 STARTS----	
							END IF;
							-----ARKADEEP CHANGES 13/11/2019 ENDS----
					    ELSIF NVL(tTBCHolApp,'*') ='N' AND  NVL(tFBCHolApp,'*') ='O' AND ipTransactionCurrency <> tFundbaseccy  And tpLagBasis in ('M','F') THEN 
							DBG('ARKADEEP HITS THE 3RD CHANGE HERE 5TH condition-->');
							spFmgGetNextWorkDate(ipTxnDate --ipCurrentDate
												,
												tpPaymentLag --ipNumberOfDays
												,
												t_TempWorkingDate --opNextWorkingDate
												,
												opErrorCode --opErrorCode
												,
												opErrorMessage --opErrorMsg
												,
												ipModuleID --ipModuleID
												,
												tpEntityID --ipEntityId
												,
												tpEntityType --ipEntityType
												);
							-----ARKADEEP CHANGES 13/11/2019 STARTS----	
							IF v_SHR = 'P' THEN
							DBG('Skipping Transaction Currency Check as will be recalculating in the prior section if holiday or not 1');
							ELSE
							-----ARKADEEP CHANGES 13/11/2019 ENDS----
							WHILE sfFmgISHoliday(TO_CHAR(t_TempWorkingDate, 'dd/mm/yyyy'),tFundbaseccy, 'Y') LOOP
								spFmgGetNextWorkDate(t_TempWorkingDate --ipCurrentDate
													,
													1 --ipNumberOfDays
													,
													t_TempWorkingDate --opNextWorkingDate
													,
													opErrorCode --opErrorCode
													,
													opErrorMessage --opErrorMsg
													,
													ipModuleID --ipModuleID
													,
													tpEntityID --ipEntityId
													,
													tpEntityType --ipEntityType
													);
							END LOOP;
							-----ARKADEEP CHANGES 13/11/2019 STARTS----	
							END IF;
							-----ARKADEEP CHANGES 13/11/2019 ENDS----
							tpSettlementDate:=t_TempWorkingDate;
							tpTempDate := tpSettlementDate;
						ELSE 
						DBG('ARKADEEP HITS THE 3RD CHANGE HERE 6TH condition-->');
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS
						--Harish@UAT/916 Changes 26-MAR-20 Starts
						--If Payment Lag is negative then E-OUTOFRANGE pops up on calling spFmgGetNextWorkDate.
						--Therefore when it is negative, calling spfmggetprevworkdate and passing payment lag days (changing sign to +ve) to calculate the backdated date.
						IF tpPaymentLag < 0 THEN 
						spfmggetprevworkdate(ipTxnDate --ipCurrentDate
											,
											 -1*tpPaymentLag --ipNumberOfDays
											,
											 tpSettlementDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tpEntityID --ipEntityId
											,
											 tpEntityType --ipEntityType
											 );
						ELSE
						--Harish@UAT/916 Changes 26-MAR-20 Ends						
						spFmgGetNextWorkDate(ipTxnDate --ipCurrentDate
											,
											 tpPaymentLag --ipNumberOfDays
											,
											 tpSettlementDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tpEntityID --ipEntityId
											,
											 tpEntityType --ipEntityType
											 );

						--Harish@UAT/916 Changes 26-MAR-20 Starts
						END IF;
						--Harish@UAT/916 Changes 26-MAR-20 Ends
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- START
						END IF;
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;

						dbg(' Pay lag - Date based on lag basis ----> ' || tpSettlementDate);

						-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 Start
						tpTempDate := tpSettlementDate;
					ELSE
						/* Case when Lag Basis is Currency AND Payment Lag Currency is not Null.*/
						spFmgGetNextWorkDate(ipTxnDate --ipCurrentDate
											,
											 tpPaymentLag --ipNumberOfDays
											,
											 tpSettlementDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tPayLagCurr --ipEntityId
											,
											 'Y' --ipEntityType
											 );

						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						tpTempDate := tpSettlementDate;
						dbg(' I am inside the IF cond yippie ' || TO_CHAR(tpTempDate, 'dd/mm/yyyy'));
						/*
						Below LOOP will ensure that the Settlement date obtained is neither a Transaction Currency holiday
						nor a Payment Lag Currency Holiday
						*/
						LOOP
							IF sfFmgISHoliday(TO_CHAR(tpTempDate, 'dd/mm/yyyy'), tpEntityID, tpEntityType) THEN
								spFmgGetNextWorkDate(tpTempDate --ipCurrentDate
													,
													 1 --ipNumberOfDays
													,
													 tpTempDate --opNextWorkingDate
													,
													 opErrorCode --opErrorCode
													,
													 opErrorMessage --opErrorMsg
													,
													 ipModuleID --ipModuleID
													,
													 tpEntityID --ipEntityId
													,
													 tpEntityType --ipEntityType
													 );
								IF opErrorCode <> 'I-SUCCESS' THEN
									RAISE ExitExcep;
								END IF;
								dbg(' I am inside the IF cond yippie2 ' || TO_CHAR(tpTempDate, 'dd/mm/yyyy'));
								IF sfFmgISHoliday(TO_CHAR(tpTempDate, 'dd/mm/yyyy'), tPayLagCurr, 'Y') THEN
									spFmgGetNextWorkDate(tpTempDate --ipCurrentDate
														,
														 1 --ipNumberOfDays
														,
														 tpTempDate --opNextWorkingDate
														,
														 opErrorCode --opErrorCode
														,
														 opErrorMessage --opErrorMsg
														,
														 ipModuleID --ipModuleID
														,
														 tPayLagCurr --ipEntityId
														,
														 'Y' --ipEntityType
														 );
									IF opErrorCode <> 'I-SUCCESS' THEN
										RAISE ExitExcep;
									END IF;
									dbg(' I am inside the IF cond yippie3 ' || TO_CHAR(tpTempDate, 'dd/mm/yyyy'));
								ELSE
									dbg('yippie 4 ');
									EXIT;
								END IF;
							ELSE
								EXIT;
								--dbg('yippie 5 ');
							END IF;
						END LOOP;

						IF NVL(v_SHR, '~') <> 'P' THEN
							tpSettlementDate := tpTempDate;
						END IF;
					END IF;
					dbg(' Settlement Due date is when payment lag > 0 ----> ' || tpSettlementDate);
					
					--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: starts
					spCmnCheckClientCtry('PSCMNSETTLEDT',tPSCMNSETTLEDT, ipmoduleid);
					dbg(' client country tPSCMNSETTLEDT - ' || tPSCMNSETTLEDT);
					Dbg('To fundid : ' || PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID);
					--SHAZIA : HSBC : TAO : Dealings : 22-AUG-2024 : Starts
					IF tPSCMNSETTLEDT <> 0 THEN
						--ANJANI : HSBC : TAO : Dealings : 23-OCT-2024 : Starts
						--tPSCMNSETTLEDT := pkgTransactiondal_custom.fnGetCltCtrySetDueDateCal(PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID);
						dbg(' PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID ---> ' || PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID);
						tPSCMNSETTLEDT := pkgTransactiondal_custom.fnGetCltCtrySetDueDateCal(PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID, PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID);
						--ANJANI : HSBC : TAO : Dealings : 23-OCT-2024 : Ends
						dbg(' client country tPSCMNSETTLEDT ---> ' || tPSCMNSETTLEDT);
					END IF;
					--SHAZIA : HSBC : TAO : Dealings : 22-AUG-2024 : Ends
					IF tPSCMNSETTLEDT <> 0 THEN
								IF sfFmgISHoliday(TO_CHAR(tpSettlementDate, 'dd/mm/yyyy'), PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID, 'F') THEN
									spFmgGetNextWorkDate(tpSettlementDate --ipCurrentDate
														,
														 1 --ipNumberOfDays
														,
														 tpSettlementDate --opNextWorkingDate
														,
														 opErrorCode --opErrorCode
														,
														 opErrorMessage --opErrorMsg
														,
														 ipModuleID --ipModuleID
														,
														 PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID --ipEntityId
														,
														 'F' --ipEntityType
														 );
									IF opErrorCode <> 'I-SUCCESS' THEN
										RAISE ExitExcep;
									END IF;
									dbg(' settlement date for in leg ' || TO_CHAR(tpSettlementDate, 'dd/mm/yyyy'));
								END IF;						
					END IF;	
					dbg(' settlement date for in leg ' || TO_CHAR(tpSettlementDate, 'dd/mm/yyyy'));
					--FCIS_14.4.0.0.0$HSBCMINT :: Notional Switch :: 05-May-2022 :: ends
					
					--FCIS_12.4.0.0.0$HSBCHK_R5  :: Thulasiram.s :: IUT1#628 :: 21-dec-2017 - Start
					/*The settlement date variable is going as null causing many issues below, hence assigning txn date to start with */
					IF tpSettlementDate IS NULL THEN
						tpSettlementDate := ipTxnDate;
					END IF;
					--FCIS_12.4.0.0.0$HSBCHK_R5  :: Thulasiram.s :: IUT1#628 :: 21-dec-2017 - End
					IF v_SHR = 'P' THEN
						dbg(' I AM HERE BEFORE CALL ' || tpSettlementDate || ' tpEntityIDTemp ' || tpEntityIDTemp);
						IF tpLagBasis <> 'Y' OR (tpLagBasis = 'Y' AND tPayLagCurr IS NULL) THEN
							OrigTPSettlementDate := getOrigSettlementDate(tpSettlementDate, tpEntityID, tpEntityType);
							dbg(' I AM HERE AFTER CALL ' || OrigTPSettlementDate || ' tpSettlementDate ' || tpSettlementDate);
							
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- START						
						DBG('ARKADEEP HITS THE 4th CHANGE HERE-->');
						Begin
						  Select f.fundbasecurrency 
							into tFundbaseccy 
						  From  Funddemographicstbl f
						  where f.fundid = ipFundID
						  And f.latestrule <> 0;
						Exception
						  WHEN NO_DATA_FOUND THEN
						  tFundbaseccy :='';
						  When Others Then
						  tFundbaseccy :='';
						End;
						DBG('tFundbaseccy	------> '||tFundbaseccy);
						DBG('tplagbasis --->'||tplagbasis);
						DBG('tpEntityID----->'||tpEntityID);
						DBG('tpEntityType----->'||tpEntityType);
						DBG('ipTransactionCurrency ---->'|| ipTransactionCurrency);
						DBG('tFundbaseccy		  -----> '||tFundbaseccy); 
						
					  	IF NVL(tTBCHolApp,'*') ='N' AND  NVL(tFBCHolApp,'*') IN ('Y','O') AND ipTransactionCurrency <> tFundbaseccy And tpLagBasis in ('M','F') THEN
							--arkadeep changes 11/08/2019 Starts---
							opPrevWorkingDate:= tpSettlementDate;
							--arkadeep changes 11/08/2019 Ends---
							DBG('ARKADEEP HITS THE 4th CHANGE HERE 1ST condition-->');
							DBG('Inside tTBCHolApp is N for ipTransactionCurrency');
							DBG('tpSettlementDate ---->'||tpSettlementDate);
							while 	sfFmgISHoliday(TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'), tFundbaseccy, 'Y') LOOP
									blnHoliday := TRUE;
									spFmgGetPrevWorkDate(opPrevWorkingDate --ipCurrentDate
														,
														1 --ipNumberOfDays
														,
														opPrevWorkingDate --opNextWorkingDate
														,
														opErrorCode --opErrorCode
														,
														opErrorMessage --opErrorMsg
														,
														ipModuleID --ipModuleID
														,
														tpEntityID --ipEntityId
														,
														tpEntityType --ipEntityType
														);
							END LOOP;
								dbg(' AFTER GET PREVIOUS DATE ' || opPrevWorkingDate || ' tpSettlementDate ' || tpSettlementDate);
						ELSIF NVL(tTBCHolApp,'*') ='Y' AND  NVL(tFBCHolApp,'*') ='N' AND ipTransactionCurrency <> tFundbaseccy  And tpLagBasis in ('M','F') THEN 
							--arkadeep changes 11/08/2019 Starts---
							opPrevWorkingDate:= tpSettlementDate;
							--arkadeep changes 11/08/2019 Ends---
							DBG('ARKADEEP HITS THE 4th CHANGE HERE 2nd condition-->');
							DBG('Inside tTBCHolApp is N for ipTransactionCurrency');
							DBG('OrigTPSettlementDate ---->'||OrigTPSettlementDate);
							while 	sfFmgISHoliday(TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y') LOOP
									blnHoliday := TRUE;
									spFmgGetPrevWorkDate(opPrevWorkingDate --ipCurrentDate
														,
														1 --ipNumberOfDays
														,
														opPrevWorkingDate --opNextWorkingDate
														,
														opErrorCode --opErrorCode
														,
														opErrorMessage --opErrorMsg
														,
														ipModuleID --ipModuleID
														,
														tpEntityID --ipEntityId
														,
														tpEntityType --ipEntityType
														);
							END LOOP;
						ELSIF NVL(tTBCHolApp,'*') ='Y' AND  NVL(tFBCHolApp,'*') IN ('Y','O') AND ipTransactionCurrency <> tFundbaseccy And tpLagBasis in ('M','F') THEN 
						  		DBG('ARKADEEP HITS THE 4th CHANGE HERE 3RD condition-->');
							--arkadeep changes 11/08/2019 Starts---
							opPrevWorkingDate:= tpSettlementDate;
							--arkadeep changes 11/08/2019 Ends---
								new_Count :=0;
								tpEntityIDTemp:='';
								tpEntityTypeTemp :='';
								WHILE new_Count <= 2
								LOOP
									IF new_Count = 0 THEN
									tpEntityIDTemp   := ipTransactionCurrency;
									tpEntityTypeTemp := 'Y';
									ELSIF new_Count = 1 THEN
									tpEntityIDTemp   := NVL(tFundbaseccy, '~');
									tpEntityTypeTemp := 'Y';
									ELSIF new_Count = 2 THEN
										tpEntityIDTemp   := tpEntityID;
										tpEntityTypeTemp := tpEntityType;
									END IF;
										
									IF NVL(tpEntityIDTemp, '~') <> '~' AND sfFmgISHoliday(TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'), tpEntityIDTemp, tpEntityTypeTemp) THEN
										dbg('Holiday for>> ' || tpEntityIDTemp||' :Date: '||opPrevWorkingDate);
										blnHoliday := TRUE;
										spFmgGetPrevWorkDate(opPrevWorkingDate --ipCurrentDate
														,
														1 --ipNumberOfDays
														,
														opPrevWorkingDate --opNextWorkingDate
														,
														opErrorCode --opErrorCode
														,
														opErrorMessage --opErrorMsg
														,
														ipModuleID --ipModuleID
														,
														tpEntityIDTemp --ipEntityId
														,
														tpEntityTypeTemp --ipEntityType
														);
										new_Count := -1;
										IF opErrorCode <> 'I-SUCCESS' THEN
											RAISE ExitExcep;
										END IF;
									END IF;
									new_Count := new_Count + 1;
								END LOOP;
								new_Count :=0;
								tpEntityIDTemp:='';
								tpEntityTypeTemp :='';
						ELSIF NVL(tTBCHolApp,'*') in ('Y','N') AND  NVL(tFBCHolApp,'*') ='Y' AND ipTransactionCurrency = tFundbaseccy And tpLagBasis in ('M','F') THEN 
						  		DBG('ARKADEEP HITS THE 4th CHANGE HERE 4th condition-->');
							--arkadeep changes 11/08/2019 Starts---
							opPrevWorkingDate:= tpSettlementDate;
							--arkadeep changes 11/08/2019 Ends---
								new_Count :=0;
								tpEntityIDTemp:='';
								tpEntityTypeTemp :='';
								WHILE new_Count <= 1
								LOOP
									IF new_Count = 0 THEN
									tpEntityIDTemp   := NVL(tFundbaseccy, '~');
									tpEntityTypeTemp := 'Y';
									ELSIF new_Count = 1 THEN
										tpEntityIDTemp   := tpEntityID;
										tpEntityTypeTemp := tpEntityType;
									END IF;
										
									IF NVL(tpEntityIDTemp, '~') <> '~' AND sfFmgISHoliday(TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'), tpEntityIDTemp, tpEntityTypeTemp) THEN
										dbg('Holiday for>> ' || tpEntityIDTemp||' :Date: '||opPrevWorkingDate);
										blnHoliday := TRUE;
										spFmgGetPrevWorkDate(opPrevWorkingDate --ipCurrentDate
														,
														1 --ipNumberOfDays
														,
														opPrevWorkingDate --opNextWorkingDate
														,
														opErrorCode --opErrorCode
														,
														opErrorMessage --opErrorMsg
														,
														ipModuleID --ipModuleID
														,
														tpEntityIDTemp --ipEntityId
														,
														tpEntityTypeTemp --ipEntityType
														);
										new_Count := -1;
										IF opErrorCode <> 'I-SUCCESS' THEN
											RAISE ExitExcep;
										END IF;
									END IF;
									new_Count := new_Count + 1;
								END LOOP;
								new_Count :=0;
								tpEntityIDTemp:='';
								tpEntityTypeTemp :='';
						-----Arkadeep changes starts 19/11/2019 ----
						ELSIF NVL(tTBCHolApp,'*') in ('Y','N') AND  NVL(tFBCHolApp,'*') ='N' AND ipTransactionCurrency = tFundbaseccy And tpLagBasis in ('M','F') THEN 
						  		DBG('ARKADEEP HITS THE 4th CHANGE HERE 4th condition-->');
							    opPrevWorkingDate:= tpSettlementDate;
								IF sfFmgISHoliday(TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'), tpEntityID, tpEntityType) THEN
								blnHoliday := TRUE;
								spFmgGetPrevWorkDate(opPrevWorkingDate --ipCurrentDate
													,
													 1 --ipNumberOfDays
													,
													 opPrevWorkingDate --opNextWorkingDate
													,
													 opErrorCode --opErrorCode
													,
													 opErrorMessage --opErrorMsg
													,
													 ipModuleID --ipModuleID
													,
													 tpEntityID --ipEntityId
													,
													 tpEntityType --ipEntityType
													 );
								dbg(' AFTER GET PREVIOUS DATE here' || opPrevWorkingDate || ' tpSettlementDate ' || tpSettlementDate);
							END IF;
						-----Arkadeep changes starts 19/11/2019 ----
						ELSE 
						DBG('ARKADEEP HITS THE 4th CHANGE HERE 5th condition-->');
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS		
							IF sfFmgISHoliday(TO_CHAR(OrigTPSettlementDate, 'dd/mm/yyyy'), tpEntityID, tpEntityType) THEN
								blnHoliday := TRUE;
								spFmgGetPrevWorkDate(OrigTPSettlementDate --ipCurrentDate
													,
													 1 --ipNumberOfDays
													,
													 opPrevWorkingDate --opNextWorkingDate
													,
													 opErrorCode --opErrorCode
													,
													 opErrorMessage --opErrorMsg
													,
													 ipModuleID --ipModuleID
													,
													 tpEntityID --ipEntityId
													,
													 tpEntityType --ipEntityType
													 );
								dbg(' AFTER GET PREVIOUS DATE ' || opPrevWorkingDate || ' tpSettlementDate ' || tpSettlementDate);
							END IF;
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- STARTS
						end if;						
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS
						ELSE
							Dbg('This block will provide the settlement date when Payment Lag currency is maintained AND holiday rule is "Prior".');
							Dbg('Settlement date before callig getOrigSettlementDate:: ' || tpSettlementDate);
							Dbg('tPayLagCurr before callig getOrigSettlementDate:: ' || tPayLagCurr);
							OrigTPSettlementDate := getOrigSettlementDate(tpSettlementDate, tPayLagCurr, 'Y');
							dbg(' I AM HERE AFTER CALL ' || OrigTPSettlementDate || ' tpSettlementDate ' || tpSettlementDate);
							IF sfFmgISHoliday(TO_CHAR(OrigTPSettlementDate, 'dd/mm/yyyy'), tPayLagCurr, 'Y') THEN
								blnHoliday := TRUE;
								spFmgGetPrevWorkDate(OrigTPSettlementDate --ipCurrentDate
													,
													 1 --ipNumberOfDays
													,
													 opPrevWorkingDate --opNextWorkingDate
													,
													 opErrorCode --opErrorCode
													,
													 opErrorMessage --opErrorMsg
													,
													 ipModuleID --ipModuleID
													,
													 tPayLagCurr --ipEntityId
													,
													 'Y' --ipEntityType
													 );
								dbg(' AFTER GET PREVIOUS DATE ' || opPrevWorkingDate || ' tpSettlementDate ' || tpSettlementDate);
							END IF;

							opPrevWorkingDate := NVL(opPrevWorkingDate, tpSettlementDate);
							dbg(' I am inside the IF cond yippie786 ' || TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'));
							LOOP
								IF sfFmgISHoliday(TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'), tpEntityID, tpEntityType) THEN
									blnHoliday := TRUE;
									spFmgGetPrevWorkDate(opPrevWorkingDate --ipCurrentDate
														,
														 1 --ipNumberOfDays
														,
														 opPrevWorkingDate --opNextWorkingDate
														,
														 opErrorCode --opErrorCode
														,
														 opErrorMessage --opErrorMsg
														,
														 ipModuleID --ipModuleID
														,
														 tpEntityID --ipEntityId
														,
														 tpEntityType --ipEntityType
														 );
									IF opErrorCode <> 'I-SUCCESS' THEN
										RAISE ExitExcep;
									END IF;
									dbg(' I am inside the IF cond yippie7 ' || TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'));
									IF sfFmgISHoliday(TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'), tPayLagCurr, 'Y') THEN
										blnHoliday := TRUE;
										spFmgGetPrevWorkDate(opPrevWorkingDate --ipCurrentDate
															,
															 1 --ipNumberOfDays
															,
															 opPrevWorkingDate --opNextWorkingDate
															,
															 opErrorCode --opErrorCode
															,
															 opErrorMessage --opErrorMsg
															,
															 ipModuleID --ipModuleID
															,
															 tPayLagCurr --ipEntityId
															,
															 'Y' --ipEntityType
															 );
										IF opErrorCode <> 'I-SUCCESS' THEN
											RAISE ExitExcep;
										END IF;
										dbg(' I am inside the IF cond yippie8 ' || TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'));
									ELSE
										dbg('yippie 9 ');
										EXIT;
									END IF;
								ELSE
									dbg('yippie 10 ');
									EXIT;
								END IF;
							END LOOP;
						END IF;

						IF opPrevWorkingDate >= ipTxnDate AND blnHoliday THEN
							tpSettlementDate := opPrevWorkingDate;
						ELSIF opPrevWorkingDate < ipTxnDate THEN
							tpSettlementDate := tpTempDate;
						END IF;
						dbg(' Previous date is ----> ' || tpSettlementDate);
					END IF;
				END IF;
				/*
				Commented the below code
				-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 End

				--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR1 SFR#19 Salonee :: 11-Apr-2011 :: Start
				IF v_SHR = 'P' THEN
					spFMGGetCalendarDetails(tpSettlementDate
									, 1                --ipnumberofdayspre
									, 0                --ipnumberofdaysnext
									, ipModuleID
									, tholiday
									, opPrevWorkingDate
									, tnextworkdate
									, opErrorCode
									, opErrorMessage
									, tpEntityID
									, tpEntityType
									);
					--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 19-Apr-2011 :: Start
					newtpSettlementDate := opPrevWorkingDate;
					dbg('NEW newtpSettlementDate' || newtpSettlementDate);
					new_Count := 0;
					WHILE new_Count <= 2 LOOP
						IF new_Count= 0 THEN
							tpEntityID      := 'SYSTEM';
							tpEntityType    := 'S';
						ELSIF new_Count = 1 THEN
							tpEntityID      := ipFundID;
							tpEntityType    := 'F';
						ELSIF new_Count = 2 THEN
							tpEntityID      := ipTransactionCurrency;
							tpEntityType    := 'Y';
						END IF;
						dbg('NEW new_Count: ' || new_Count || ' NEW tpEntityID: ' || tpEntityID || ' NEW tpEntityType: ' || tpEntityType);
						IF sfFmgISHoliday(TO_CHAR(newtpSettlementDate,'dd/mm/yyyy'),tpEntityID,tpEntityType) THEN
							spFmgGetPrevWorkDate (  newtpSettlementDate                             --ipCurrentDate
											,   1                                                    --ipNumberOfDays
											,   tNewPreviousWorkDate                                --opNextWorkingDate
											,   opErrorCode                                         --opErrorCode
											,   opErrorMessage                                      --opErrorMsg
											,   ipModuleID                                          --ipModuleID
											,   tpEntityID                                          --ipEntityId
											,   tpEntityType                                        --ipEntityType
											 )  ;
							new_Count := -1;
							newtpSettlementDate := tNewPreviousWorkDate;
							dbg('NEW AGAIN tNewPreviousWorkDate: ' || tNewPreviousWorkDate);
						END IF;
						--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 19-Apr-2011 :: End
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
						--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 19-Apr-2011 :: Start
						newtpSettlementDate := newtpSettlementDate;
						dbg('NEW new_Count: ' || new_Count || ' NEW tNewPreviousWorkDate: ' || tNewPreviousWorkDate || ' NEW newtpSettlementDate: ' || newtpSettlementDate);
						new_Count := new_Count + 1;
					END LOOP;
					dbg('NEW again newtpSettlementDate' || newtpSettlementDate);
					IF newtpSettlementDate < ipTxnDate THEN
						newtpSettlementDate := tpSettlementDate;
					END IF;
					opPrevWorkingDate := newtpSettlementDate;
					dbg('NEW opPrevWorkingDate' || opPrevWorkingDate);
					IF opPrevWorkingDate < ipTxnDate THEN
						tpSettlementDate := ipTxnDate;
					ELSE
					--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 19-Apr-2011 :: Start
						tpSettlementDate := opPrevWorkingDate;
					END IF;    --FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 19-Apr-2011
				dbg(' Next Currency working date - pay lag - is ' || tpSettlementDate);
				END IF;

					--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR1 SFR#19 Salonee :: 11-Apr-2011 :: End


				END IF;
				*/ -- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011
			ELSE
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016
				-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 Start
				/* tpEntityID AND tpEntityType was going as Null when the Payment Lag was 0 */
				IF tpLagBasis = 'S' THEN
					tpEntityID   := 'SYSTEM';
					tpEntityType := 'S';
				ELSIF tpLagBasis = 'F' THEN
					tpEntityID   := ipFundID;
					tpEntityType := 'F';
				ELSIF tpLagBasis = 'Y' THEN
					tpEntityID   := ipTransactionCurrency;
					tpEntityType := 'Y';
				ELSIF tpLagBasis = 'M' THEN
					tpEntityID   := tAMCID;
					tpEntityType := 'M';
				END IF;

				/*  Assign The date to the O/P settlement date */
				--opSettlementDate := tpSettlementDate;
				tpSettlementDate := ipTxnDate;
			END IF;

			dbg(' Settlement date in Pay lag ----> ' || tpSettlementDate);

			--check IF the output date is currency working date or not
			IF tpLagBasis <> 'Y' OR tpPaymentLag = 0 THEN
				-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 Start
				/* Commented the below code
				IF sfFmgISHoliday(TO_CHAR(tpSettlementDate,'dd/mm/yyyy'),ipTransactionCurrency,'Y') THEN
					dbg(' Currency holiday for ' || ipTransactionCurrency);
					spFmgGetNextWorkDate (  tpSettlementDate                                --ipCurrentDate
									,   1                                                   --ipNumberOfDays
									,   tpTempDate                                          --opNextWorkingDate
									,   opErrorCode                                         --opErrorCode
									,   opErrorMessage                                      --opErrorMsg
									,   ipModuleID                                          --ipModuleID
									,   ipTransactionCurrency                               --ipEntityId
									,   'Y'                                                 --ipEntityType
							)  ;

					IF opErrorCode <> 'I-SUCCESS' THEN
						RAISE ExitExcep;
					END IF;
					tpSettlementDate := tpTempDate;


				*/

				/*
				The below code will derive the Settlement date using After holiday rule. IF AFS specific is on, THEN need to derive a date which is
				not a fund holiday IF Calendar basis is "Fund", transaction currency holiday as well as Payment lag currency holiday IF maintained.
				*/
				--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- START

				tFundbaseccy :='';
				if tpLagBasis in ('M','F') then
				DBG('Arkadeep Hits the 5th Change');
					Begin
							Select f.fundbasecurrency 
								into tFundbaseccy 
							From  Funddemographicstbl f
							where f.fundid = ipFundID
							And f.latestrule <> 0;
							Exception
							WHEN NO_DATA_FOUND THEN
							tFundbaseccy :='';
							When Others Then
							tFundbaseccy :='';
					End;
				end if;
				--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS
				
				
				tpTempDate := tpSettlementDate;
				new_Count  := 0;
				---ARKADEEP CHANGES STARTS----
				/*
				WHILE new_Count <= 2	
				*/
				WHILE new_Count <= 3	
				---ARKADEEP CHANGES STARTS----
				LOOP
				--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 05-NOV-2019 -- START
				/*
				Based on fundbase currency and transaction based currency holiday applicable flag we need to skip the holiday checks.
				Below piece of code skips the checking according to the flag and fund base currency and transaction based currency match.
				*/
				IF new_Count = 0 and tTBCHolApp = 'N'  AND tFBCHolApp in ('Y','O') AND ipTransactionCurrency <> tFundbaseccy And tpLagBasis in ('M','F')  then
					new_Count  :=1;
					DBG('SKIPPING HOLIDAY CHECK FOR TRANSACTION BASE CURRENCY at paylag currency check--->'||tFundbaseccy);
					DBG('Arkadeep Hits the 5th Change 1st alter');
				elsIF new_Count IN (0,1) and tTBCHolApp = 'Y' and tFBCHolApp = 'N' AND ipTransactionCurrency = tFundbaseccy And tpLagBasis in ('M','F')  then
					new_Count  := 2;
					DBG('SKIPPING HOLIDAY CHECK FOR FUND BASE CURRENCY at paylag currency check --->'||tFundbaseccy);
					DBG('Arkadeep Hits the 5th Change 2nd alter');
				elsIF new_Count IN (0,1) and tTBCHolApp = 'N' and tFBCHolApp = 'N'  And tpLagBasis in ('M','F')  then
					new_Count  := 2;
					DBG('SKIPPING HOLIDAY CHECK FOR FUND BASE CURRENCY at paylag currency check --->'||tFundbaseccy);
					DBG('Arkadeep Hits the 5th Change 3rd alter');
				elsIF new_Count = 1 and tTBCHolApp = 'Y' and tFBCHolApp = 'N' AND ipTransactionCurrency <> tFundbaseccy And tpLagBasis in ('M','F')  then
					new_Count  := 2;
					DBG('SKIPPING HOLIDAY CHECK FOR FUND BASE CURRENCY at paylag currency check --->'||tFundbaseccy);
					DBG('Arkadeep Hits the 5th Change 4th alter');
				END IF;
				--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 05-NOV-2019 -- ENDS
				-----arkadeep changes starts------
				
					IF new_Count = 0 THEN
						tpEntityIDTemp   := ipTransactionCurrency;
						tpEntityTypeTemp := 'Y';
				--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 05-NOV-2019 -- STARTS		
				/*	
					ELSIF new_Count = 1 THEN
						tpEntityIDTemp   := NVL(tPayLagCurr, '~');
						tpEntityTypeTemp := 'Y';
					ELSIF new_Count = 2 THEN
				*/	
					ELSIF new_Count = 1 AND tpLagBasis in ('M','F') THEN
						tpEntityIDTemp   := NVL(tFundbaseccy, '~');
						tpEntityTypeTemp := 'Y';
					ELSIF new_Count = 2 THEN
						tpEntityIDTemp   := NVL(tPayLagCurr, '~');
						tpEntityTypeTemp := 'Y';
					ELSIF new_Count = 3 THEN
				--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 05-NOV-2019 -- ENDS
						dbg('I am ghere asjaks ' || tpEntityID || ' tpEntityID ' || tpEntityType);
						IF tAFSSpecific <> 0 AND tpEntityType = 'F' THEN
							tpEntityIDTemp   := tpEntityID;
							tpEntityTypeTemp := tpEntityType;
						ELSE
							EXIT;
						END IF;
					END IF;

					IF NVL(tpEntityIDTemp, '~') <> '~' AND sfFmgISHoliday(TO_CHAR(tpTempDate, 'dd/mm/yyyy'), tpEntityIDTemp, tpEntityTypeTemp) THEN
						dbg(' Currency holiday for ' || tpEntityIDTemp);
						spFmgGetNextWorkDate(tpTempDate --ipCurrentDate
											,
											 1 --ipNumberOfDays
											,
											 tpTempDate --opNextWorkingDate
											,
											 opErrorCode --opErrorCode
											,
											 opErrorMessage --opErrorMsg
											,
											 ipModuleID --ipModuleID
											,
											 tpEntityIDTemp --ipEntityId
											,
											 tpEntityTypeTemp --ipEntityType
											 );
						new_Count := -1;
						IF opErrorCode <> 'I-SUCCESS' THEN
							RAISE ExitExcep;
						END IF;
					END IF;
					new_Count := new_Count + 1;
				END LOOP;

				IF NVL(v_SHR, '~') <> 'P' THEN
					DBG('Shazz..' || tpTempDate);
					tpSettlementDate := tpTempDate;
				END IF;

				dbg(' Settlement Due date is when payment lag = 0 ----> ' || tpSettlementDate);

				IF v_SHR = 'P' THEN
					/* For handling prior holiday rule */
					dbg(' I AM HERE BEFORE CALL2 ' || tpSettlementDate || ' tpEntityIDTemp ' || tpEntityIDTemp);

					dbg(' I am inside the if cond yippie62 ' || TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'));

					opPrevWorkingDate := tpSettlementDate;
					dbg(' I am inside the if cond yippie7862 ' || TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'));

					blnHoliday := FALSE;
					new_Count  := 0;
					--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 05-NOV-2019 -- START
					/*
					WHILE new_Count <= 2
					*/	
					WHILE new_Count <= 3
					--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 05-NOV-2019 -- ENDS
					LOOP
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 05-NOV-2019 -- START
						/*
						Based on fundbase currency and transaction based currency holiday applicable flag we need to skip the holiday checks.
						Below piece of code skips the checking according to the flag and fund base currency and transaction based currency match.
						*/
						IF new_Count = 0 and tTBCHolApp = 'N'  AND tFBCHolApp in ('Y','O') AND ipTransactionCurrency <> tFundbaseccy And tpLagBasis in ('M','F')  then
							new_Count  :=1;
							DBG('SKIPPING HOLIDAY CHECK FOR TRANSACTION BASE CURRENCY at paylag currency check --->'||tFundbaseccy);
							DBG('Arkadeep Hits the 5th Change 5th alter');
						elsIF new_Count IN (0,1) and tTBCHolApp = 'Y' and tFBCHolApp = 'N' AND ipTransactionCurrency = tFundbaseccy And tpLagBasis in ('M','F')  then
							new_Count  := 2;
							DBG('SKIPPING HOLIDAY CHECK FOR FUND BASE CURRENCY at paylag currency check --->'||tFundbaseccy);
							DBG('Arkadeep Hits the 5th Change 6th alter');
						elsIF new_Count IN (0,1) and tTBCHolApp = 'N' and tFBCHolApp = 'N'  And tpLagBasis in ('M','F')  then
							new_Count  := 2;
							DBG('SKIPPING HOLIDAY CHECK FOR FUND BASE CURRENCY at paylag currency check --->'||tFundbaseccy);
							DBG('Arkadeep Hits the 5th Change 7th alter');
						elsIF new_Count = 1 and tTBCHolApp = 'Y' and tFBCHolApp = 'N' AND ipTransactionCurrency <> tFundbaseccy And tpLagBasis in ('M','F')  then
							new_Count  := 2;
							DBG('SKIPPING HOLIDAY CHECK FOR FUND BASE CURRENCY at paylag currency check --->'||tFundbaseccy);
							DBG('Arkadeep Hits the 5th Change 8th alter');
						END IF;
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 05-NOV-2019 -- ENDS
						

						IF new_Count = 0 THEN
							tpEntityIDTemp   := ipTransactionCurrency;
							tpEntityTypeTemp := 'Y';
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 05-NOV-2019 -- STARTS
						/*
						ELSIF new_Count = 1 THEN
							tpEntityIDTemp   := NVL(tPayLagCurr, '~');
							tpEntityTypeTemp := 'Y';
						ELSIF new_Count = 2 THEN
						*/	
						ELSIF new_Count = 1 AND tpLagBasis in ('M','F') THEN
							tpEntityIDTemp   := NVL(tFundbaseccy, '~');
							tpEntityTypeTemp := 'Y';
						ELSIF new_Count = 2 THEN
							tpEntityIDTemp   := NVL(tPayLagCurr, '~');
							tpEntityTypeTemp := 'Y';
						ELSIF new_Count = 3 THEN
						--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 05-NOV-2019 -- ENDS
							dbg(' HJASHA ' || tAFSSpecific || ' ' || tpEntityType);
							IF tAFSSpecific <> 0 AND tpEntityType = 'F' THEN
								tpEntityIDTemp   := tpEntityID;
								tpEntityTypeTemp := tpEntityType;
							ELSE
								EXIT;
							END IF;
						END IF;
						
						

						IF NVL(tpEntityIDTemp, '~') <> '~' AND
						   sfFmgISHoliday(TO_CHAR(opPrevWorkingDate, 'dd/mm/yyyy'), tpEntityIDTemp, tpEntityTypeTemp) THEN
							dbg(' Currency holiday for 2' || tpEntityIDTemp);
							blnHoliday := TRUE;
							spFmgGetPrevWorkDate(opPrevWorkingDate --ipCurrentDate
												,
												 1 --ipNumberOfDays
												,
												 opPrevWorkingDate --opNextWorkingDate
												,
												 opErrorCode --opErrorCode
												,
												 opErrorMessage --opErrorMsg
												,
												 ipModuleID --ipModuleID
												,
												 tpEntityIDTemp --ipEntityId
												,
												 tpEntityTypeTemp --ipEntityType
												 );
							new_Count := -1;
							IF opErrorCode <> 'I-SUCCESS' THEN
								RAISE ExitExcep;
							END IF;
							IF opPrevWorkingDate < ipTxnDate THEN
								EXIT;
							END IF;
						END IF;
						new_Count := new_Count + 1;
					END LOOP;
					IF opPrevWorkingDate >= ipTxnDate AND blnHoliday THEN
						tpSettlementDate := opPrevWorkingDate;
					ELSIF opPrevWorkingDate < ipTxnDate THEN
						tpSettlementDate := tpTempDate;
					END IF;
				END IF;

				dbg(' Previous date is ---->2 ' || tpSettlementDate || ' opPrevWorkingDate ' || opPrevWorkingDate || ' tpTempDate ' || tpTempDate);

				/*
				-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 End
				--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR1 SFR#19 Salonee :: 11-Apr-2011 :: Start
				dbg(' Settlement Due date is when payment lag = 0 ----> ' || tpSettlementDate);
				IF v_SHR = 'P' THEN
					spFMGGetCalendarDetails(tpSettlementDate
									, 1                --ipnumberofdayspre
									, 0                --ipnumberofdaysnext
									, ipModuleID
									, tholiday
									, opPrevWorkingDate
									, tnextworkdate
									, opErrorCode
									, opErrorMessage
									, tpEntityID
									, tpEntityType
									);

					IF opErrorCode <> 'I-SUCCESS' THEN
						RAISE ExitExcep;
					END IF;

					--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 18-Apr-2011 :: Start
					IF opPrevWorkingDate < ipTxnDate THEN
						tpSettlementDate := ipTxnDate;
					ELSE
					--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 18-Apr-2011 :: End
						tpSettlementDate := opPrevWorkingDate;
					END IF;    --FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 18-Apr-2011
					dbg(' Previous date is ----> ' || tpSettlementDate);
				END IF;
					--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR1 SFR#19 Salonee :: 11-Apr-2011 :: End
				*/ -- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011

				--Gothandaraman Starts Retro Changes on 05-10-2004 For FCIS5.9 -Done by Prathish@AFS-UAT5.5/183--Prathish@AFS-UAT5.5/183
				--Suman@AFS RetroTesting* FCIS5.9 SCF4*28-oct-2004-This should be Based on ClientCtry>>
				-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 Start
				/*
				   This piece of code not required now, as this thing is already handled in above loops. So Commenting the same.
				   -- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 End
				   IF tAFSSpecific<>0 THEN
					--Suman@AFS RetroTesting* FCIS5.9 SCF4*28-oct-2004<<
					dbg(' tpPaymentLag  ' || tpPaymentLag );
					IF tpLagBasis = 'F' THEN
						LOOP
							tCount := tCount + 1;
							dbg(' tCount ' || tCount );
							IF tCount > 100 THEN    --This count exit should be removed later...
								EXIT;
							END IF;
							dbg(' tpTempDate ' || tpTempDate || tpEntityID);
							IF sfFmgISHoliday(TO_CHAR(tpTempDate,'dd/mm/yyyy'),tpEntityID,'F') THEN
								spFMGGetNextWorkDate(tpTempDate,1,tpSettlementDate,opErrorCode,opErrorMessage,ipModuleID,tpEntityID,tpLagBasis);
								dbg(' tpSettlementDate' || tpSettlementDate);
								IF sfFmgISHoliday(TO_CHAR(tpSettlementDate,'dd/mm/yyyy'),ipTransactionCurrency,'Y') THEN
									spFMGGetNextWorkDate(tpSettlementDate,1,tpTempDate,opErrorCode,opErrorMessage,ipModuleID,ipTransactionCurrency,'Y');
								ELSE
									tpSettlementDate := tpTempDate;
									dbg(' tpSettlementDate1' || tpSettlementDate);
									EXIT;
								END IF;
							ELSE
								tpSettlementDate := tpTempDate;
								dbg(' tpSettlementDate2' || tpSettlementDate);
								EXIT;
							END IF;
						END LOOP;
						END IF;
					--Suman@AFS RetroTesting* FCIS5.9 ITR2 SCF6*28-oct-2004>>
				END IF;
				-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 Start
				*/
				-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 End
				--Suman@AFS RetroTesting* FCIS5.9 ITR2 SCF6*28-oct-2004<<
				--Gothandaraman Ends Retro Changes on 05-10-2004 For FCIS5.9 -Done by Prathish@AFS-UAT5.5/183--Prathish@AFS-UAT5.5/183
				--END IF; -- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011

				dbg(' Next Currency working date - pay lag - is ' || tpSettlementDate);
			END IF;
			/*  Assign The date to the O/P settlement date */
			opSettlementDate := tpSettlementDate;
		END IF;
		RETURN TRUE;

	EXCEPTION
	    WHEN NO_DATA_FOUND THEN
            RETURN FALSE;	
			
		WHEN OTHERS THEN
			RETURN FALSE;
			
	END sfGetSettlementDate;

	Procedure spGetMOPLag(ipSubPaymentMode ModeOfPaymentTbl.SubPaymentMode%TYPE, tPaymentLag Out SettlementCycleTbl_Custom.PayMentLag%TYPE)
	Is
		tMaxClearingPeriod 		ModeOfPaymentTbl.MaxClearingPeriod%TYPE := 0;
		tTmpMaxClearingPeriod	ModeOfPaymentTbl.MaxClearingPeriod%TYPE := 0;
	Begin
		Dbg('Inside spGetMOPLag...');
		Dbg('ipSubPaymentMode:::: ' || ipSubPaymentMode);
		IF ipSubPaymentMode = 'M' THEN
			--SELECT MAX(MaxClearingPeriod) INTO tMaxClearingPeriod FROM ModeOfPaymentTbl;
			Dbg('Payment mode is MULTI payment hence derive from settlement screen payment modes');
			Dbg(pkgTransactionBll.pkgTxn.v_txnsettlementtbl.COUNT);
			IF pkgTransactionBll.pkgTxn.v_txnsettlementtbl.COUNT > 0 THEN
				FOR i IN pkgTransactionBll.pkgTxn.v_txnsettlementtbl.FIRST .. pkgTransactionBll.pkgTxn.v_txnsettlementtbl.LAST LOOP
					Dbg('Settled??? ' || pkgTransactionbll.pkgTxn.v_txnsettlementtbl(i).SettlementStatus);
					IF Nvl(pkgTransactionbll.pkgTxn.v_txnsettlementtbl(i).SettlementStatus, 'N') Not In ('R', 'RS') THEN
						--Harish@UAT/1065 Changes 29-JUN-20 Starts
						--SELECT MaxClearingPeriod INTO tTmpMaxClearingPeriod FROM ModeOfPaymentTbl WHERE SubPaymentMode = pkgTransactionbll.pkgTxn.v_txnsettlementtbl(i).SubPaymentMode;
						SELECT MaxClearingPeriod INTO tTmpMaxClearingPeriod FROM ModeOfPaymentTbl WHERE SubPaymentMode = NVL(pkgTransactionbll.pkgTxn.v_txnsettlementtbl(i).SubPaymentMode,ipSubPaymentMode);
						--Harish@UAT/1065 Changes 29-JUN-20 Ends
						IF tTmpMaxClearingPeriod >  tMaxClearingPeriod THEN
							tMaxClearingPeriod := tTmpMaxClearingPeriod;
						END IF;
					END IF;
				END LOOP;
			ELSE
				--Harish@UAT/1065 Changes 29-JUN-20 Starts
				--Uncomment the below condition.
				SELECT MaxClearingPeriod INTO tMaxClearingPeriod FROM ModeOfPaymentTbl WHERE SubPaymentMode = ipSubPaymentMode; --M
				--Harish@UAT/1065 Changes 29-JUN-20 Ends
				Null;
			END IF;
		ELSE
			SELECT MaxClearingPeriod INTO tMaxClearingPeriod FROM ModeOfPaymentTbl WHERE SubPaymentMode = ipSubPaymentMode;
		END IF;
		tPaymentLag := tMaxClearingPeriod;
		Dbg('Payment lag from MOP:: ' || tPaymentLag);
	Exception
	    WHEN NO_DATA_FOUND THEN
           	Dbg('In when others of spGetMOPLag:: ' || SqlErrm);
			Null;
			
		When Others Then
			Dbg('In when others of spGetMOPLag:: ' || SqlErrm);
			Null;
			
	End spGetMOPLag;
	---------------------------------------------------------------------------------------------------------------

BEGIN
	dbg('*********************************************************************************************START spCmnGetSettlementDt_h_Custom**********************************************************************************************');
	Dbg ('SP At start of spCmnGetSettlementDt_h_Custom');
	Dbg ('ipTransactionType:::::: ' || ipTransactionType);
	/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start
	-- as fund merger PS case as all dates will be equal to txn date
	*/
	IF pkgTransaction_h_Custom.pkgMergerTransactionType = 'PS' THEN
		-- skipping if it is FM txn
		opSettlementDate	:= ipTransactionDate;
		opFXDealDate		:= pkgTransaction_h_Custom.pkgExchangeRateDate;
		opFXValueDate		:= pkgTransaction_h_Custom.pkgExchangeRateDate;
		opErrorCode    		:= 'I-SUCCESS';
		opErrorNumber  		:= 20056;
		opErrorMessage 		:= 'SUCCESSFULY RETURN';
		RETURN;
	END IF;
	/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
	/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Auto Redemption Changes :: 06-May-2018 :: Start
	-- even for auto redemption txn case as well as all dates will be equal to txn date
	*/
	IF pkgTransaction_h_Custom.pkgAutoRedemptionTxn	= 'Y' AND ipTransactionType	= '03' THEN
		-- skipping if it is auto redemption txn
		opSettlementDate	:= ipTransactionDate;
		opFXDealDate		:= ipTransactionDate;
		opFXValueDate		:= ipTransactionDate;
		opErrorCode    		:= 'I-SUCCESS';
		opErrorNumber  		:= 20056;
		opErrorMessage 		:= 'SUCCESSFULY RETURN';
		RETURN;
	END IF;
	/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Auto Redemption Changes :: 06-May-2018 :: End*/
	
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
	Dbg('SP pkgAgentCode : ' || pkgAgentCode);
	--Get the Txn Agent
	--IF pkgTxnBll_Custom.g_action = 'ENRITXN' THEN
	If ipAgentCode Is Null Or ipAgentCode = pkgGlobal.AgentCode Then
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: #681 :: Ajay Varma R :: 22-June-2016 :: Start
		--moved select tAgentCode inside IF, as the same required only for "Enrich"
		--SELECT 	EntityID
		SELECT 	NVL(EntityID,ipAgentCode)
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: #681 :: Ajay Varma R :: 22-June-2016 :: End
		INTO	tAgentCode
		FROM 	UHIntermediaryTbl
		WHERE 	UnitHolderID  = ipUnitHolderID
		AND 	EntityType = 'A';
		Dbg('SP tAgentCode : ' || tAgentCode);
		pkgAgentCode 	:= tAgentCode;
	ELSE
		pkgAgentCode 	:= ipAgentCode;
	END IF;

	Dbg('SP pkgAgentCode 1 : ' || pkgAgentCode);
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End


	--Karthik Ravi 12.4 Sanity Test #48 - Start
	--ipTransactionDate can be transaction date, price date OR dealing date (it depends settings)
	--So we can NOT depend on ipTransactionDate any more
	--So ipTransactionDate cannot be used for arriving fund rule record
	--Hence store original transaction date into a global variable "pkActualTransactionDate"
	pkActualTransactionDate := Nvl(pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.TransactionDate, ipTransactionDate);
	Dbg('Original transaction number :: ' || pkActualTransactionDate);
	--Karthik Ravi 12.4 Sanity Test #48 - End





	/* CHECK HERE THE VALUS IS VALID OR NOT */

	IF ipFundID IS NULL THEN
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: Start
		--as in Kernel "ertb_msgs", message is different, "Response is Empty" will come, so making error message in sync
		--opErrorCode    := 'E-MANFIELD';
		opErrorCode    := 'E-FUNDIDMANDATORY';
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: End
		opErrorNumber  := 20232;
		opErrorMessage := 'FundID is Mandatory';
		RAISE ExitExcep;
	END IF;

	IF ipUnitHolderID IS NULL THEN
		opErrorCode    := 'E-UNITHOLDERIDMAND';
		opErrorNumber  := 20305;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: Start
		--as in Kernel "ertb_msgs", message is different, "Response is Empty" will come, so making error message in sync
		--opErrorMessage := 'UnitHolderId is Mandatory';
		opErrorMessage := 'Unit Holder must be entered';
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: End
		RAISE ExitExcep;
	END IF;

	IF pkgAgentCode IS NULL THEN
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: Start
		--as in Kernel "ertb_msgs", message is different, "Response is Empty" will come, so making error message in sync
		--opErrorCode    := 'E-AGENTCDMAND';
		opErrorCode    := 'E-AGENTCODEMAND';
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: End
		opErrorNumber  := 22964;
		opErrorMessage := 'Agentcode is Mandatory';
		RAISE ExitExcep;
	END IF;

	IF ipTransactionType IS NULL THEN
		opErrorCode    := 'E-TXNTYPEMAND';
		opErrorNumber  := 21062;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: Start
		--as in Kernel "ertb_msgs", message is different, "Response is Empty" will come, so making error message in sync
		--opErrorMessage := 'Transactiontype is Mandatory';
		opErrorMessage := 'Transaction Type Is Mandatory';
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: End
		RAISE ExitExcep;
	END IF;

	-- FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Switch Trade Date : Ajay Raina :: 15-June-2011 Start
	spCmnCheckClientCtry('SWITCHINCUTOFF', tSwitchCutOff, ipmoduleid);
	--Harish@UAT/950 Changes 22-APR-20 Starts
	DBG('OFSHK tSwitchCutOff: '|| tSwitchCutOff);
	--Harish@UAT/950 Changes 22-APR-20 Ends
	IF tSwitchCutOff = 0 THEN
		-- FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Switch Trade Date : Ajay Raina :: 15-June-2011 End
		--Harish@UAT/950 Changes 22-APR-20 Starts
		--When users tried to place a UTDTXN04 trade, Transaction Date Is Mandatory is popped up since ipTransactionDate was blank inspite of application having the transaction date.
		DBG('OFSHK pkActualTransactionDate: '|| pkActualTransactionDate);
		DBG('OFSHK pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.TransactionDate: '|| pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.TransactionDate);
		DBG('OFSHK ipTransactionDate: '|| ipTransactionDate);
		--IF ipTransactionDate IS NULL THEN
		IF pkActualTransactionDate IS NULL THEN
		DBG('OFSHK ipTransactionDate is NUll. E-TXNDATEMAND: Transaction Date Is Mandatory');
		--Harish@UAT/950 Changes 22-APR-20 Ends
			opErrorCode    := 'E-TXNDATEMAND';
			opErrorNumber  := 21040;
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: Start
			--as in Kernel "ertb_msgs", message is different, "Response is Empty" coming, so making error message in sync
			--opErrorMessage := 'TransactionDate is Mandatory';
			opErrorMessage := 'Transaction Date Is Mandatory';
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: End
			RAISE ExitExcep;
		END IF;
	END IF; -- FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Switch Trade Date : Ajay Raina :: 15-June-2011

	spCmnCheckClientCtry('PRICECURRENCY', tPriceCurrencyParam, ipModuleId);
	IF tPriceCurrencyParam = 0 THEN
		IF ipTransactionCurrency IS NULL THEN
			opErrorCode    := 'E-ISMAND';
			opErrorNumber  := 24541;
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: Start
			--as in Kernel "ertb_msgs", message is different, "Response is Empty" will come, so making error message in sync
			--opErrorMessage := 'TransactionCurrency is Mandatory';
			opErrorMessage := 'Currency is Mandatory.';
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1581 :: Salonee :: 02-Aug-2016 :: End
			RAISE ExitExcep;
		END IF;
	END IF; --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011

	/* Check For Client Country Specific */
	spCmnCheckClientCtry('AFSSPECIFIC', tAFSSpecific, ipModuleID);

	--IF tAFSSpecific <> 0 THEN --Vazeem@HSBC FCIS 6.5 UAT/3131 commented AFSSpecific
	IF ipUHAccountType IS NULL THEN
		IF c_UHAccountType%ISOPEN THEN
			CLOSE c_UHAccountType;
		END IF;

		FOR EachRec IN c_UHAccountType
		LOOP
			tUHAccountType := EachRec.UHAccountType;
		END LOOP;
	END IF;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
	--Madhusoodanan GTAP CR2342 09-JUN-2009 start
	BEGIN
		SELECT AMCID
		  INTO tAMCID
		  FROM UnitHolderTbl
		 WHERE UnitHolderID = ipUnitholderID
		   AND Auth_Stat = 'A';
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			BEGIN
				SELECT AMCID
				  INTO tAMCID
				  FROM UnitHolderTbl
				 WHERE UnitHolderID = ipUnitholderID
				   AND Auth_Stat = 'U';
			EXCEPTION
			    WHEN NO_DATA_FOUND THEN
             		tAMCID := NULL;
				WHEN OTHERS THEN
					tAMCID := NULL;
						
			END;
		WHEN OTHERS THEN
			tAMCID := NULL;
	END;
	Dbg('tAMCID: ' || tAMCID);
	--Madhusoodanan GTAP CR2342 09-JUN-2009 end

	--Pankaj R5 Start
	IF c_TxnProcRuleTbl%ISOPEN THEN
	CLOSE c_TxnProcRuleTbl;
	END IF;
	FOR eachrec IN c_TxnProcRuleTbl
	LOOP
		tPaymentLag                  := NVL(EachRec.PaymentLag, 0);
		tLagBasis                    := EachRec.PaymentLagCalendarBasis;
		tPayLagCurr                  := EachRec.PayLagCurrency;
		tSettlementMethod            := EachREc.Settlementmethod;
		tFBCHolApp                   := EachRec.Fbccalendarapp;
	--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- START
		tTBCHolApp                   := EachRec.Tbccalendarapp;
	--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS
		IF NVL(tSettlementMethod,'*') = 'M' And ipTransactionType = '02' THEN --MOP to be considered only for Subscription transaction
			tRowFetched                := 1;
			Dbg('Payment lag before calling spGetMOPLag: ' || tPaymentLag);
			spGetMOPLag(ipSubPaymentMode, tPaymentLag);
			Dbg('Payment lag after calling spGetMOPLag: ' || tPaymentLag);
		END IF;
		--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT2 R5 :: #741 :: TANMAY :: 05-FEB-2018 :: 44 added as RIS also has to go by LAG maintained.
		--If ipTransactionType = '02' And ipRefType = 'PS' Then
		--Tarun@HSBC UAT/365 Changes 01-Jun-2018 Start
		--If ipTransactionType = '02' And ipRefType in ('PS','44') Then
		If ipTransactionType = '02' And ipRefType in ('PS','44','BB') Then
		--Tarun@HSBC UAT/365 Changes 01-Jun-2018 End
			--spGetPseudoSwitchLag_h_Custom(ipFundID, );
			Dbg('To fundid to get lag from pseudo switch lag maintenance: ' || PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID);
			Dbg('From  fundid to get lag from pseudo switch lag maintenance: ' || PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID);
			Dbg('IP Fund id:: ' || ipFundID);
			--Harish@UAT/1090 Changes 09-JUL-20 Starts
			--To derive correct settlement date for PSIN trade.
			--When 02PS is created by EOD\Mini EOD, the FundID would be for 02 and SubscriptionFundID would be blank. Therefore handling it separately.			
			IF PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID IS NOT NULL THEN
			   DBG('OFSHK PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID: '|| PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID);
			--Harish@UAT/1090 Changes 09-JUL-20 Ends
			spgetpseudoswitchlag_h_custom(PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID, --ipFundID,
										  PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID,
										  tSwitchLag,
										  tPSLagOption,
										  tCalendarBasis,
										  tDateDerivationBasic,
										  True
										  );
			--Harish@UAT/1090 Changes 09-JUL-20 Starts
			ELSE --PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID IS NULL
				DBG('OFSHK PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID is NULL');
				DBG('OFSHK1 tFUNDID: '||tFUNDID);
				DBG('OFSHK1 pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.ReferenceNumber: '||pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.ReferenceNumber);
						BEGIN
						--Harish@UAT/1219 Changes 08-SEP-20 Starts						
						--tFUNDID := NULL;
						tFUNDID := '*';						
						t03TRANSACTIONDATE := TO_DATE('01-JAN-1900','DD-MON-YYYY');
						t03SettlementDate := TO_DATE('01-JAN-1900','DD-MON-YYYY');
						t03FromPriceDate := TO_DATE('01-JAN-1900','DD-MON-YYYY');
						t03DealingDate := TO_DATE('01-JAN-1900','DD-MON-YYYY');																		
						--SELECT FUNDID
						  --INTO tFUNDID
						SELECT FUNDID, TRANSACTIONDATE, SETTLEMENTDATE, FROMPRICEDATE, DEALINGDATE
						  INTO tFUNDID, t03TRANSACTIONDATE, t03SettlementDate, t03FromPriceDate, t03DealingDate						  
						--Harish@UAT/1219 Changes 08-SEP-20 Ends						  
						  FROM CONSOLIDATEDTXNTBL K
						 WHERE K.TRANSACTIONNUMBER = pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.ReferenceNumber
						   AND K.TRANSACTIONTYPE = '03';				
						   --AND K.REFTYPE = 'PS';
					EXCEPTION					
						WHEN NO_DATA_FOUND THEN
							--Harish@UAT/1219 Changes 08-SEP-20 Starts						
							--tFUNDID := NULL;
							tFUNDID := '*';
						    t03TRANSACTIONDATE := TO_DATE('01-JAN-1900','DD-MON-YYYY');
						    t03SettlementDate := TO_DATE('01-JAN-1900','DD-MON-YYYY');
						    t03FromPriceDate := TO_DATE('01-JAN-1900','DD-MON-YYYY');
						    t03DealingDate := TO_DATE('01-JAN-1900','DD-MON-YYYY');								
							--Harish@UAT/1219 Changes 08-SEP-20 Ends							
							DBG('OFSHK In NO_DATA_FOUND EXCEPTION. Failed to get Fund ID');
							DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
							DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);
							RAISE ExitExcep;								
						WHEN OTHERS THEN
							--Harish@UAT/1219 Changes 08-SEP-20 Starts						
							--tFUNDID := NULL;
							tFUNDID := '*';
						    t03TRANSACTIONDATE := TO_DATE('01-JAN-1900','DD-MON-YYYY');
						    t03SettlementDate := TO_DATE('01-JAN-1900','DD-MON-YYYY');
						    t03FromPriceDate := TO_DATE('01-JAN-1900','DD-MON-YYYY');
						    t03DealingDate := TO_DATE('01-JAN-1900','DD-MON-YYYY');								
							--Harish@UAT/1219 Changes 08-SEP-20 Ends	
							DBG('OFSHK In OTHERS EXCEPTION. Failed to get data Fund ID');
							DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
							DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);
							RAISE ExitExcep;
					END;
				DBG('OFSHK2 tFUNDID: '||tFUNDID);
				DBG('OFSHK PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID: '||PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID);
			spgetpseudoswitchlag_h_custom(tFUNDID, --REDEMPTIONFUNDID
										  PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID, --SUBSCRIPTIONFUNDID
										  tSwitchLag,
										  tPSLagOption,
										  tCalendarBasis,
										  tDateDerivationBasic,
										  True
										  );	
				--Harish@UAT/1219 Changes 08-SEP-20 Starts		
                DBG('OFSHK2 tSwitchLag: '||tSwitchLag);
				DBG('OFSHK2 tPSLagOption: '||tPSLagOption);
				DBG('OFSHK2 tCalendarBasis: '||tCalendarBasis);										  
				DBG('OFSHK2 tDateDerivationBasic: '||tDateDerivationBasic);	
				--Following Enrich Logic for PSIN settlement derivation during the actual PSIN trade generation.			
				IF IPTRANSACTIONTYPE = '02' AND IPREFTYPE = 'PS' AND NVL(PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM,'~') = 'S' THEN				
					IF tDateDerivationBasic = 'S' AND tPSLagOption <> 'N' Then
							IF tPSLagOption = 'T' Then
								tLagOptionDate := t03TRANSACTIONDATE;
							ELSIF tPSLagOption = 'S' Then
								tLagOptionDate := t03SettlementDate;
							ELSIF tPSLagOption = 'P' Then
								tLagOptionDate := t03FromPriceDate;
							ELSIF tPSLagOption = 'D' Then
								tLagOptionDate := t03DealingDate;
							ELSE
								tLagOptionDate := t03DealingDate;
							DBG('OFSHK Lag date option from switch lag maintenance i.e. tLagOptionDate: '||tLagOptionDate);
						    End If;
				    END IF;
				END IF;					
				--Harish@UAT/1219 Changes 08-SEP-20 Ends		
				
			END IF;
			--Harish@UAT/1090 Changes 09-JUL-20 Ends
			If tDateDerivationBasic = 'S' And tPSLagOption != 'N' Then
				tPaymentLag := tSwitchLag;
				tLagBasis := tCalendarBasis;
				tRowFetched                := 1;
				tSettlementMethod := 'T';
				tSwichLagMaintanceExist  :='Y';
			End If;
		End If;

		Dbg('tSettlementMethod::: ' || tSettlementMethod);
		Dbg('tFBCHolApp::: ' || tFBCHolApp);
		Dbg('tPaymentLagtPaymentLagtPaymentLag: ' || tPaymentLag);
	END LOOP;
	--Pankaj R5 End


	--get the distributor rule for the account TYPE by passing tUHAccountType
	--IF the row is found THEN assign tRowFetched
	--get the payment or settlement related fields
	--Abhishek :: IFS-ORA637 : FCIS 6.5.0.0.0$HSBCHK_R38 :: CRF2746 :: Start
	----Pankaj R5 Start
	IF tRowFetched = 0 THEN
	----Pankaj R5 end

		IF c_TxnProcRuleTbl%ISOPEN THEN
			CLOSE c_TxnProcRuleTbl;
		END IF;
		FOR eachrec IN c_TxnProcRuleTbl
		LOOP
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
			--IF EachRec.IgnoreSettlementCycle <>0 THEN
			IF NVL(EachRec.IgnoreSettlementCycle, 'N') <> 'N' THEN
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
				tPaymentLag := NVL(EachRec.PaymentLag, 0);
				tLagBasis   := EachRec.PaymentLagCalendarBasis;
				tPayLagCurr := EachRec.PayLagCurrency;
				tRowFetched := 1; -- moved here
			END IF;
		END LOOP;
		Dbg('tRowFetched after c_TxnProcRuleTbl: ' || tRowFetched);
	----Pankaj R5 Start
	END IF;
	----Pankaj R5 end

	IF tRowFetched = 0 THEN
		--Abhishek :: IFS-ORA637 : FCIS 6.5.0.0.0$HSBCHK_R38 :: CRF2746 :: End
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
		IF c_DistRule%ISOPEN THEN
			CLOSE c_DistRule;
		END IF;

		FOR EachRec IN c_DistRule(tUHAccountType)
		LOOP
			IF EachRec.SettlementBasis = 'P' THEN
				tPaymentLag := NVL(EachRec.PaymentLag, 0);
				tLagBasis   := EachRec.PaymentLagBasis;
			ELSE
				tSTFreq := EachRec.SettlementFrequency;
				--tSTDay     := NVL(EachRec.SettlementDay,0);
				IF NVL(EachRec.SettlementDay, 0) = 0 THEN
					opErrorCode    := 'E-INVSETTDAY';
					opErrorNumber  := 90025;
					opErrorMessage := 'Settlement day cannot be zero';
					RAISE ExitExcep;
				ELSE
					tSTDay := EachRec.SettlementDay;
				END IF;
			END IF;
			tRowFetched := 1;
		END LOOP;
	END IF; -- Abhishek :: IFS-ORA637 : FCIS 6.5.0.0.0$HSBCHK_R38 :: CRF2746 :: Added for tRowFetched = 0
	--END IF;  --Vazeem@HSBC FCIS 6.5 UAT/3131 commented AFSSpecific
	Dbg('tRowFetched after c_DistRule: ' || tRowFetched);
	--get the fund rule IF dist rule not found
	--fill only payment lag related fields
	IF tRowFetched = 0 THEN
		IF c_TxnProcRuleTbl%ISOPEN THEN
			CLOSE c_TxnProcRuleTbl;
		END IF;
		FOR eachrec IN c_TxnProcRuleTbl
		LOOP
			tPaymentLag := NVL(EachRec.PaymentLag, 0);
			tLagBasis   := EachRec.PaymentLagCalendarBasis;
			-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 Start
			tPayLagCurr := EachRec.PayLagCurrency;
			-- Ajay HSBC CRF-2466 - Deriving Settlement Date additionally on Payment Lag Currency - done on 30-Sep-2011 End


		END LOOP;
    END IF;
	--FCIS_12.4.0.0.0$HSBCHK_R9 (2243- Negative payment lag change) :: SAGAR :: to skip negative payment lag check - 13:Dec:2018 -- START
	IF tpaymentlag < 0 THEN
		tnegativepaymentlag := 'Y';
	END IF;
	dbg('tnegativepaymentlag : ' || tnegativepaymentlag);
	--FCIS_12.4.0.0.0$HSBCHK_R9 (2243- Negative payment lag change) :: SAGAR :: to skip negative payment lag check - 13:Dec:2018 -- END
	Dbg('tPaymentLag::: ' || tPaymentLag);
	Dbg('tLagBasis::: ' || tLagBasis);
	Dbg('tPayLagCurr::: ' || tPayLagCurr);
	Dbg('tSettlementMethod::: ' || tSettlementMethod);
	Dbg('tFBCHolApp::: ' || tFBCHolApp);
	--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- START
	dbg('tTBCHolApp::: ' || tTBCHolApp);
	--FCIS_12.4.0.0.0$HSBCHK_R10.5 (400078146- Transaction-TW) :: ARKADEEP :: TBC Holiday and FBC Holiday changes - 30-OCT-2019 -- ENDS
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R2 :: #253 :: Joseph :: 22-Sept-16 :: Start
	/*
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R2 :: #253 :: Sankar :: 19-Sept-16 :: Start
	--tTempTxnDate := ipTransactionDate;
	dbg('Sankar now');
	dbg('Reference Settlement duedate ' || pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate);
	--tTempTxnDate := ipTransactionDate;
	IF pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate IS NOT NULL THEN
		tTempTxnDate := pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate;
	ELSE
      tTempTxnDate := ipTransactionDate;
	END IF;
    --FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R2 :: #253 :: Sankar :: 19-Sept-16 :: End
	*/
	--Harish@UAT/1219 Changes 08-SEP-20 Starts		
	IF IPTRANSACTIONTYPE = '02' AND IPREFTYPE = 'PS' AND NVL(PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM,'~') = 'S' AND NVL(tLagOptionDate,TO_DATE('01-JAN-1900','DD-MON-YYYY')) <> TO_DATE('01-JAN-1900','DD-MON-YYYY') THEN	
		tTempTxnDate := tLagOptionDate;
		DBG('OFSHK-1 tTempTxnDate: '||tTempTxnDate);		
	ELSE 	
	--Harish@UAT/1219 Changes 08-SEP-20 Ends
		tTempTxnDate := ipTransactionDate;	
		DBG('OFSHK-2 tTempTxnDate: '||tTempTxnDate);
	--Harish@UAT/1219 Changes 08-SEP-20 Starts			
	END IF;	
	--Harish@UAT/1219 Changes 08-SEP-20 Ends		
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R2 :: #253 :: Joseph :: 22-Sept-16 :: End
	--Neha Angrish@FCIS12.1 R4 - Forward FX changes 12-sep-2017 - Start

	DBG('tAMCID'||tAMCID);
	BEGIN
		dbg('inside selection for forward fx '||tFwdFXRate);
		SELECT NVL(ForwardFX,'N')
		INTO tFwdFXRate
		FROM EntityBaseTbl_custom
		WHERE EntityID=tAMCID
		And EntityType = 'M'
		;
		dbg('after selection for forward fx '||tFwdFXRate);

	EXCEPTION
	WHEN NO_DATA_FOUND THEN
        tFwdFXRate := 'N';	
	WHEN OTHERS THEN
		tFwdFXRate := 'N';
	
	END;
	dbg('tFwdFXRate'||tFwdFXRate);
	--pkgCmnData.spCmnCheckClientCtry('FORWARD_FX_RATE', tFwdFXRate, ipModuleId);-- commented part to add new parameter in entity maintenance
	--Neha Angrish@FCIS12.1 R4 - Forward FX changes 12-sep-2017 - end

	IF NOT sfGetSettlementDate(tTempTxnDate --ipTxnDate
							  ,
							   tSTFreq --ipSTFreq
							  ,
							   tSTDay --ipSTDay
							  ,
							   tPaymentLag --ipPaymentLag
							  ,
							   tLagBasis --ipLagBasis
							  ,
							   tStartDate --opStartDate
							  ,
							   tEndDate --opEndDate
							  ,
							   tSettlementDate --opSettlementDate
							  ,
							   opErrorCode --opErrorCode
							  ,
							   opErrorNumber --opErrorNumber
							  ,
							   opErrorMessage --opErrorMessage
							   ) THEN
		RAISE ExitExcep;
	END IF;

	--check IF this is in current cycle or not
	--IF not
	--FCIS_12.4.0.0.0$HSBCHK_R9 (2243- Negative payment lag change) :: SAGAR :: to skip negative payment lag check - 13:Dec:2018 -- START
    --IF tsettlementdate < ttemptxndate AND ( tswichlagmaintanceexist <> 'Y' AND tpaymentlag < 0) THEN
	IF tsettlementdate < ttemptxndate AND ( tswichlagmaintanceexist <> 'Y' AND tpaymentlag < 0 AND tnegativepaymentlag <> 'Y' ) THEN
	--FCIS_12.4.0.0.0$HSBCHK_R9 (2243- Negative payment lag change) :: SAGAR :: to skip negative payment lag check - 13:Dec:2018 -- END
		dbg(' Oops!! Move to next cycle ');

		tTempTxnDate := tEndDate + 1;

		--clear the variables
		IF NOT sfGetSettlementDate(tTempTxnDate --ipTxnDate
								  ,
								   tSTFreq --ipSTFreq
								  ,
								   tSTDay --ipSTDay
								  ,
								   tPaymentLag --ipPaymentLag
								  ,
								   tLagBasis --ipLagBasis
								  ,
								   tStartDate --opStartDate
								  ,
								   tEndDate --opEndDate
								  ,
								   tSettlementDate --opSettlementDate
								  ,
								   opErrorCode --opErrorCode
								  ,
								   opErrorNumber --opErrorNumber
								  ,
								   opErrorMessage --opErrorMessage
								   ) THEN
			RAISE ExitExcep;
		END IF;
	END IF;
	--END IF;

	IF NVL(tFBCHolApp,'*') = 'Y' and ipTransactionType in ('03','02') THEN

		Select f.fundbasecurrency
		  into tFundbaseccy
		From  Funddemographicstbl f
		where f.fundid = ipFundID
		and f.latestrule <> 0; -- This is inside because to avoid extra select.
		/*This procedure is called because it will take care of FBC and TBC both...*/
		If tFundbaseccy <> ipTransactionCurrency THEN
			WHILE sfFmgISHoliday(TO_CHAR(tSettlementDate, 'dd/mm/yyyy'),tFundbaseccy, 'Y') LOOP
				IF NOT sfGetSettlementDate(tSettlementDate --ipTxnDate
										  ,
										   tSTFreq --ipSTFreq
										  ,
										   tSTDay --ipSTDay
										  ,
										   1 --ipPaymentLag-- This is once because one day we want to move.
										  ,
										   tLagBasis --ipLagBasis
										  ,
										   tStartDate --opStartDate
										  ,
										   tEndDate --opEndDate
										  ,
										   tSettlementDate --opSettlementDate
										  ,
										   opErrorCode --opErrorCode
										  ,
										   opErrorNumber --opErrorNumber
										  ,
										   opErrorMessage --opErrorMessage
									   ) THEN
					RAISE ExitExcep;
				END IF;
			END LOOP;
		End If;
		Dbg('tSysDerivedSettDate--->'||tSysDerivedSettDate);
		Dbg('tSettlementDate--->'||tSettlementDate);
	End If;

	--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT R5 :: #499 :: TANMAY :: 07-DEC-2017 :: START
	/*START*/
	--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT2 R5 :: #741 :: TANMAY :: 05-FEB-2018 :: 44 added as RIS also has to go by LAG maintained.
	DBG('pkgTxnBll_Custom.pkgPSCalledFrom--------------------->'||pkgTxnBll_Custom.pkgPSCalledFrom);
	--Tarun@HSBC UAT/365 Changes 01-Jun-2018 Start
	--IF PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.TransactionType='02' AND PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.RefType in ('PS','44')
	--Harish@UAT/1090 Changes 09-JUL-20 Starts
	--Excluding PSIN trades from re-derivation of the PSIN settlement date.
	--IF PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.TransactionType='02' AND PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.RefType in ('PS','44','BB')
	IF PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.TransactionType='02' AND PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.RefType in ('44','BB')
	--Harish@UAT/1090 Changes 09-JUL-20 Ends
	--Tarun@HSBC UAT/365 Changes 01-Jun-2018 End
	--Tarun@HSBC UAT/368 Changes 07-Jun-2018 Start
	--AND PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.MAKER_ID='SYSTEM' AND pkgTxnBll_Custom.pkgPSCalledFrom='NONNOTIONALPSEUDO' THEN
	AND PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.MAKER_ID='SYSTEM' AND (pkgTxnBll_Custom.pkgPSCalledFrom='NONNOTIONALPSEUDO' OR PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.RefType ='BB') THEN
	--Tarun@HSBC UAT/368 Changes 07-Jun-2018 End
		BEGIN
			SELECT DATEDERIVEDDROMLAG,SUBSCRIPTIONTRANSACTIONDATE
			  INTO tToSkipOrNot,tDateDerivedSwitchOut
			FROM  pseudoswitchdetailstbl_custom
			WHERE referencenumber=PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.REFERENCENUMBER
			AND inserttime =(Select max(inserttime) from pseudoswitchdetailstbl_custom where referencenumber=PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.REFERENCENUMBER);
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				dbg('OLD RECORD AND NOT PRESENT IN pseudoswitchdetailstbl_custom TABLE PLEASE DO THE NEEDFUL...........');
				tToSkipOrNot:='N';
			WHEN OTHERS THEN
			    dbg('OLD RECORD AND NOT PRESENT IN pseudoswitchdetailstbl_custom TABLE PLEASE DO THE NEEDFUL...........');
				tToSkipOrNot:='N';
		END;

		IF tToSkipOrNot='Y' and tDateDerivedSwitchOut<>tSettlementDate THEN
			tSettlementDate:=tDateDerivedSwitchOut;
		END IF;
	END IF;
	/*END*/
	--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT R5 :: #499 :: TANMAY :: 07-DEC-2017 :: END

	tSysDerivedSettDate := tSettlementDate;
	Dbg('tSysDerivedSettDate--->'||tSysDerivedSettDate);

	--Salonee IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Settlement Due Date calculation Start
	ISDebug.WriteLine(' SALONEE tSettlementDate: ' || tSettlementDate);
	-- FCIS_14.6.0.0.0$HSBCHKA_R8.8 :: STP SDD(Fix) :: Siva :: 18-Feb-2022 :: Starts
	spCmnCheckClientCtry('PSCMNSETTLEDT',tPSCMNSETTLEDT, ipmoduleid);
	dbg(' client country tPSCMNSETTLEDT - ' || tPSCMNSETTLEDT);
	--SHAZIA : HSBC : TAO : Dealings : 22-AUG-2024 : Starts
	IF tPSCMNSETTLEDT <> 0 THEN
		--ANJANI : HSBC : TAO : Dealings : 23-OCT-2024 : Starts
		--tPSCMNSETTLEDT := pkgTransactiondal_custom.fnGetCltCtrySetDueDateCal(PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID);
		dbg(' PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID ---> ' || PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID);
		tPSCMNSETTLEDT := pkgTransactiondal_custom.fnGetCltCtrySetDueDateCal(PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.SubscriptionFundID, PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FundID);
		--ANJANI : HSBC : TAO : Dealings : 23-OCT-2024 : Ends
		dbg(' client country tPSCMNSETTLEDT ---> ' || tPSCMNSETTLEDT);
	END IF;
	DBG('Shazz pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate--->'||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate);
	DBG('Shazz tSettlementDate-->'||tSettlementDate);
	--SHAZIA : HSBC : TAO : Dealings : 22-AUG-2024 : Ends
	IF tPSCMNSETTLEDT <>  0 THEN
		pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate := GREATEST(pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate,tSettlementDate);
		-- FCIS_14.6.0.0.0$HSBCHKA_R8.8 :: GLOBALTA-19466(Fix) :: Siva :: 02-MAR-2023 :: Starts
		tSysDerivedSettDate := pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate;
		-- FCIS_14.6.0.0.0$HSBCHKA_R8.8 :: GLOBALTA-19466(Fix) :: Siva :: 02-MAR-2023 :: Ends
	END IF;
	-- FCIS_14.6.0.0.0$HSBCHKA_R8.8 :: GLOBALTA-19466(Fix) :: Siva :: 02-MAR-2023 :: Starts
	Dbg(' AFter tSysDerivedSettDate--->'||tSysDerivedSettDate);
	-- FCIS_14.6.0.0.0$HSBCHKA_R8.8 :: GLOBALTA-19466(Fix) :: Siva :: 02-MAR-2023 :: Ends
	-- FCIS_14.6.0.0.0$HSBCHKA_R8.8 :: STP SDD(Fix) :: Siva :: 18-Feb-2022 :: Ends
	--tSETTLEMENTdATE IS ALREADY DERIVED.
	-- FCIS_12.1.0.0.0$HSBCHK_Sprint6 :: settlement due date logic of Mode of Payment :: Subasre :: 31-Aug-2020 :: Start
	--If the settlement due date derived based on MOP is on or before the transaction date, the settlement due date will be updated as “Transaction date + Allocation Lag”. This allocation lag will be considering the allocation lag calendar in fund rule.
	dbg(' Subasre start');
	dbg(' tSettlementMethod :' || tSettlementMethod);
	dbg(' ipTransactionDate : ' || ipTransactionDate);
	pkgClientCtryAMC_Custom.spCmnCheckClientCtryAMC('MOPSETLALLOCLAG'
																					,tAMCID
																					,tMOPSettlementAppliable 	
																					); 
	IF NVL(tSettlementMethod,'*') = 'M' And ipTransactionType = '02' and tSettlementDate <= ipTransactionDate  AND tMOPSettlementAppliable <> 0 THEN 
	    DBG('Inside if of tMOPSettlementAppliable');
	    FOR eachrec IN c_TxnProcRuleTbl
		LOOP
			tAllocationLag      := NVL(eachrec.AllocationLag, 0);
			tAllocationLagBasis := eachrec.AllocLagCalendarBasis;
		END LOOP;
		dbg(' tAllocationLagBasis : ' || tAllocationLagBasis);
		Dbg('tAllocationLag tAllocationLag :: ' || tAllocationLag);
		IF tAllocationLag > 0 THEN
			-- this is the case of payment lag
			DBG(' ALLOCATION LAG > 0');
			IF tAllocationLagBasis = 'C' THEN
				--this is actual calendar
				DBG(' tAllocationLagBasis is c');
				tSettlementDate := ipTransactionDate + tAllocationLag;
			ELSE
				IF tAllocationLagBasis = 'S' THEN
					tpEntityID   := 'SYSTEM';
					tpEntityType := 'S';
				ELSIF tAllocationLagBasis = 'F' THEN
					tpEntityID   := ipFundID;
					tpEntityType := 'F';
				END IF;

				--GET NEXT WORK DATE CALL based on the lag basis

				dbg(' - Date Txn Date ----> ' || ipTransactionDate);
				dbg(' tAllocationLag  ----> ' || tAllocationLag);

				spFmgGetNextWorkDate(ipTransactionDate, --ipCurrentDate
									 tAllocationLag, --ipNumberOfDays
									 tSettlementDate, --opNextWorkingDate
									 opErrorCode, --opErrorCode
									 opErrorMessage, --opErrorMsg
									 ipModuleID, --ipModuleID
									 tpEntityID, --ipEntityId
									 tpEntityType --ipEntityType
									 );

				IF opErrorCode <> 'I-SUCCESS' THEN
					RAISE ExitExcep;
				END IF;
			END IF;
			dbg(' AllocationLag - Date based on lag basis ----> ' || tSettlementDate);
			If sfFmgISHoliday(TO_CHAR(tSettlementDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y') Then
				Dbg('New drived sett date is ccy holiday');
				spFmgGetNextWorkDate(tSettlementDate, --ipCurrentDate
									 1, --ipNumberOfDays
									 tSettlementDate, --opNextWorkingDate
									 opErrorCode, --opErrorCode
									 opErrorMessage, --opErrorMsg
									 ipModuleID, --ipModuleID
									 ipTransactionCurrency, --ipEntityId
									 'Y' --ipEntityType
									 );
			End If;
			Dbg('New drived sett date is ::: ' || tSettlementDate);
		END IF;
	END IF;
	-- FCIS_12.1.0.0.0$HSBCHK_Sprint6 :: settlement due date logic of Mode of Payment :: Subasre :: 31-Aug-2020 :: end

	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R2 :: #253 :: Joseph :: 22-Sept-16 :: Start
	/*
	dbg('Reference Settlement duedate ' || pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate);
	IF NVL(PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM,'~') = 'B' THEN
		IF pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate IS NOT NULL THEN
			tSettlementDate := pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate;
			Dbg('Settlement date given in the file:: ' || tSettlementDate);
		END IF;
	END IF;*/
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R2 :: #253 :: Joseph :: 22-Sept-16 :: End

	--FCIS_12.3.0.0.0$HSBCHK_R2 :: IUT  :: Sahana:: 06-Dec-16 :: Start
	--This changes are for overriding settlement due date based on clientctry
	dbg('Reference Settlement duedate ' || pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate);
	spCmnCheckClientCtry('CONTRACTSTLMT', tsettlecontractvalue, pkgGlobal.ModuleID);
	spCmnCheckClientCtry('SETLMNTDATEEDIT', tsettleactualvalue, pkgGlobal.ModuleID);
	Dbg('CONTRACTSTLMT'||tsettlecontractvalue);
	Dbg('SETLMNTDATEEDIT'||tsettleactualvalue);
	Dbg('CALLEDFROM1'||PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM);
    --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint26 :: UKTA-13468 :: Sandhya Mupparaju ::18-Oct-2019 :: Starts
    spCmnCheckClientCtry('UKHSBCSPECIFIC', tUKSpecific, ipModuleID);
    DBG('tUKSpecific :: '||tUKSpecific);
    --IF (NOT pkgTransactionBll_h_Custom.pkgCalledFromSwift) AND (tUKSpecific <> 0) THEN 
	--It should not restrict below code for TW or HK
	IF ((NOT pkgTransactionBll_h_Custom.pkgCalledFromSwift) AND (tUKSpecific <> 0)) OR (NVL(tUKSpecific,0)=0)THEN 
    --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint26 :: UKTA-13468 :: Sandhya Mupparaju ::18-Oct-2019 :: Ends
		--FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes:: 02-Jul_2022 :: Vipul Sinha Starts
        --IF NVL(PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM,'~') = 'B' AND tSwichLagMaintanceExist<>'Y' THEN
		IF NVL(PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM,'~') = 'B' AND tSwichLagMaintanceExist<>'Y' And NVL(pkgTxn.v_ConsolidatedTxnTbl.CommunicationMode,'~') <> 'NS' THEN
		--FCIS_14.5.0.0.0$HSBC :: MINT – NSCC Transaction Settlement Date Changes :: NSCC Generic Changes:: 02-Jul_2022 :: Vipul Sinha Ends
            Dbg('CALLEDFROM2'||PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM);
            IF pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate IS NOT NULL THEN
            BEGIN
                SELECT fc1.settlementtype  
                INTO  tsettlementtype 
                FROM fundcustominfotbl_custom fc1
                           ,funddemographicstbl      fc
                WHERE  fc.fundid = ipfundid
                AND    fc.once_auth = 'Y'
                AND    fc.record_stat = 'O'
                AND    fc.ruleeffectivedate =
                       (SELECT MAX(ruleeffectivedate)
                         FROM   funddemographicstbl
                         WHERE  once_auth = 'Y'
                         AND    record_stat = 'O'
                         AND    fundid = ipfundid
                         AND    ruleeffectivedate <=
                                --nvl(iptransactiondate
                                nvl(pkActualTransactionDate
                                    ,pkgglobal.appdate))
                AND    fc.fundid = fc1.fundid
                AND    fc.ruleeffectivedate = fc1.ruleeffectivedate;		
            End;
            Dbg('inside if::'||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate);
            Dbg('tsettlementtype--->'||tsettlementtype);
                IF tsettlementtype = 'C' THEN	
                Dbg('Settlement Type 1--->'||tsettlementtype);
                    IF  tsettlecontractvalue = 0 AND tsettleactualvalue = 0 THEN 				
                        tSettlementDate := tSysDerivedSettDate;
                        Dbg('value 1->'||tSettlementDate);
                    ELSIF tsettlecontractvalue = 0 AND tsettleactualvalue <> 0 THEN 
						--Sujith M.G :: GLOBALTA-16611 :: 16-Sep-2022 :: Mint :: Handling done for Post Cutoff TXN :: Starts 
                        --tSettlementDate := pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate;
						Dbg('1.pkgGlobal.gtaEnabled <> 0 ~ '||pkgGlobal.gtaEnabled);
						Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Transactiondate ~ '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Transactiondate);
						Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Orderreceiveddate ~ '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Orderreceiveddate);
						Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.TransactionType ~ '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.TransactionType);
						Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.RefType ~ '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.RefType);				
						Dbg('IPTRANSACTIONTYPE ~ '||IPTRANSACTIONTYPE);	
						Dbg('IPREFTYPE ~ '||IPREFTYPE);						
						IF pkgGlobal.gtaEnabled <> 0 And pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Transactiondate <> pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Orderreceiveddate Then
							--Joseph@HSBCMINT/GLOBALTA-16676 Changes 21-Sep-2022 START
							--tSettlementDate := tSysDerivedSettDate;
							IF IPTRANSACTIONTYPE = '02' AND IPREFTYPE = 'PS' THEN	
								Dbg('Inside If');
								tSettlementDate := pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate;
							ELSE		
								Dbg('Inside Else');
								tSettlementDate := tSysDerivedSettDate;
							END IF;
							--Joseph@HSBCMINT/GLOBALTA-16676 Changes 21-Sep-2022 END
						Else
							--FCIS_14.7.0.3.0$HSBCMINT :: PROD :: GDTA-3922 :: Ashutosh Kumar :: 03-MAY-2024 :: Starts
							--tSettlementDate := pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate;
							tSettlementDate := tSysDerivedSettDate;
							--FCIS_14.7.0.3.0$HSBCMINT :: PROD :: GDTA-3922 :: Ashutosh Kumar :: 03-MAY-2024 :: Ends
						End IF;
						--Sujith M.G :: GLOBALTA-16611 :: 16-Sep-2022 :: Mint :: Handling done for Post Cutoff TXN :: Ends 
                        Dbg('value 2->'||tSettlementDate);
                    ELSIF  tsettlecontractvalue <> 0 AND tsettleactualvalue = 0 THEN 
                        tSettlementDate := tSysDerivedSettDate;	
                        Dbg('value 3->'||tSettlementDate);
                    ELSIF  tsettlecontractvalue <> 0 AND tsettleactualvalue <> 0 THEN 
                        --Vipul@HSBC UAT/503 18-Dec-2018 Start
                        Dbg('ipRefType->'||ipRefType);
                        Dbg('ipTransactionType->'||ipTransactionType);
                        IF ipRefType = 'PS' AND ipTransactionType = '02' THEN
                            tSettlementDate :=tSysDerivedSettDate;
                        ELSE
                        --Vipul@HSBC UAT/503 18-Dec-2018 End
                            tSettlementDate := pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate;
                        --Vipul@HSBC UAT/503 18-Dec-2018 Start
                        END IF;
                        --Vipul@HSBC UAT/503 18-Dec-2018 End
                        Dbg('Value 4->'||tSettlementDate);
                    END IF;
                ELSIF  tsettlementtype = 'A' THEN
                Dbg('Settlement Type 2--->'||tsettlementtype);
                    IF  tsettlecontractvalue = 0 AND tsettleactualvalue = 0 THEN 				
                        tSettlementDate := tSysDerivedSettDate;
                        Dbg('value 1->'||tSettlementDate);
                    ELSIF tsettlecontractvalue = 0 AND tsettleactualvalue <> 0 THEN 
						--Sujith M.G :: GLOBALTA-16611 :: 16-Sep-2022 :: Mint :: Handling done for Post Cutoff TXN :: Starts 
                        --tSettlementDate := pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate;
						Dbg('2.pkgGlobal.gtaEnabled <> 0 ~ '||pkgGlobal.gtaEnabled);
						Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Transactiondate ~ '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Transactiondate);
						Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Orderreceiveddate ~ '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Orderreceiveddate);
						Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.TransactionType ~ '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.TransactionType);
						Dbg('pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.RefType ~ '||pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.RefType);
						Dbg('IPTRANSACTIONTYPE ~ '||IPTRANSACTIONTYPE);	
						Dbg('IPREFTYPE ~ '||IPREFTYPE);						
						IF pkgGlobal.gtaEnabled <> 0 And pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Transactiondate <> pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.Orderreceiveddate Then
							--Joseph@HSBCMINT/GLOBALTA-16676 Changes 21-Sep-2022 START
							--tSettlementDate := tSysDerivedSettDate;
							IF IPTRANSACTIONTYPE = '02' AND IPREFTYPE = 'PS' THEN	
								Dbg('Inside If');
								-- FCIS_14.6.0.0.0$HSBCHKA_R8.8 :: STP SDD(Fix) :: Siva :: 15-Feb-2022 :: Starts
								pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate := GREATEST(pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate,tSettlementDate);
								-- FCIS_14.6.0.0.0$HSBCHKA_R8.8 :: STP SDD(Fix) :: Siva :: 15-Feb-2022 :: Ends
								tSettlementDate := pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate;
							ELSE		
								Dbg('Inside Else');
								tSettlementDate := tSysDerivedSettDate;
							END IF;
							--Joseph@HSBCMINT/GLOBALTA-16676 Changes 21-Sep-2022 END
						Else
							--FCIS_14.7.0.3.0$HSBCMINT :: PROD :: GDTA-3922 :: Ashutosh Kumar :: 03-MAY-2024 :: Starts
							--tSettlementDate := pkgTransactionBll.pkgTxn.v_ConsolidatedTxnTbl.SettlementDate;
							tSettlementDate := tSysDerivedSettDate;
							--FCIS_14.7.0.3.0$HSBCMINT :: PROD :: GDTA-3922 :: Ashutosh Kumar :: 03-MAY-2024 :: Ends
						End IF;
						--Sujith M.G :: GLOBALTA-16611 :: 16-Sep-2022 :: Mint :: Handling done for Post Cutoff TXN :: Ends 
                        Dbg('value 2->'||tSettlementDate);
                    ELSIF  tsettlecontractvalue <> 0 AND tsettleactualvalue = 0 THEN 
                        tSettlementDate := tSysDerivedSettDate;	
                        Dbg('value 3->'||tSettlementDate);
                    ELSIF  tsettlecontractvalue <> 0 AND tsettleactualvalue <> 0 THEN 
                        tSettlementDate := tSysDerivedSettDate;
                        Dbg('Value 4->'||tSettlementDate);
                    END IF;
                END IF;
            END IF; 
        END IF; 
    --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint26 :: UKTA-13468 :: Sandhya Mupparaju ::18-Oct-2019 :: Starts
    END IF;
    --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint26 :: UKTA-13468 :: Sandhya Mupparaju ::18-Oct-2019 :: Ends
	--FCIS_12.3.0.0.0$HSBCHK_R2 :: IUT :: Sahana:: 06-Dec-16 :: End	
	--FCIS_12.4.0.0.0$HSBCHK_R6 :: DEVELOPMENT :: TANMAY:: :: START..
	--TO reduce the time why to loop through when Legal calendar is not maintained.
	IF tLagBasis='L' THEN
	tLegalNewSettlementDate := sfGetLegalSettlementDate (tSettlementDate,tLagBasis);
	DBG('tLegalNewSettlementDate'||tLegalNewSettlementDate);
	IF tLegalNewSettlementDate IS NOT NULL THEN
		tSettlementDate := tLegalNewSettlementDate;
	END IF;	
	DBG('tSettlementDate'||tSettlementDate);
	END IF;
	--FCIS_12.4.0.0.0$HSBCHK_R6 :: DEVELOPMENT :: TANMAY:: :: End..
	tPlatNewSettlementDate := sfGetPlatformSettlementDate(tSettlementDate);
	IF tPlatNewSettlementDate IS NOT NULL THEN
		tSettlementDate := tPlatNewSettlementDate;
	END IF;
	ISDebug.WriteLine(' SALONEE tPlatNewSettlementDate: ' || tPlatNewSettlementDate || ' AND tSettlementDate: ' || tSettlementDate);
	--Salonee IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Settlement Due Date calculation End
	--Raman Starts Changes on 02-May-2006 - HSBC - FCIS6.3 -PWT3.9
	--Assumption has been made that in HSBC payment lag calendar basis will be of Currency
	--Since it has been mentioned that if payment lag is one,value date will be calculated as
	--Dealing date + Dealing Date + 1 Business Day as per Currency Calendar

	--If HSBCSPECIFIC is set to true then Check Whether the system time is greater
	--than Currency cut off time. If so then get the next working date else retain the same date
	IF pkgClientCtryStructures.pkHSBCSpecific = 2 THEN
		spcmncheckclientctry('HSBCSPECIFIC', pkgClientCtryStructures.pkHSBCSpecific, ipModuleID);
	END IF;
	dbg('pkgClientCtryStructures.pkHSBCSpecific = ' || pkgClientCtryStructures.pkHSBCSpecific);
	IF pkgClientCtryStructures.pkHSBCSpecific <> 0 AND ipTransactionType = '03' THEN
		FOR EachCurrRec IN Cur_CcyCutOffTime
		LOOP
			--Sanjay Ajit @ HSBC UAT 12.3/86 on 6th March 2017 Starts
			--Two Cuto off time fields are there in CURRENCYCUTOFFTBL; field displayed in maintenace/displayed on screen is Cut_Off_Time, hence changing it to the same
			--tCurrencyCutOfftime := EachCurrRec.CutOffTime;
			tCurrencyCutOfftime := to_date(EachCurrRec.Cut_Off_Time,'HH24:MI');
			--Sanjay Ajit @ HSBC UAT 12.3/86 on 6th March 2017 Ends
			Dbg('tCurrencyCutOfftime = ' || tCurrencyCutOfftime);
		END LOOP;

		Dbg(' tSettlementDate @@@@@' || tSettlementDate);
		IF NVL(tCurrencyCutOfftime, TO_DATE('1900-01-01', 'YYYY-MM-DD')) = TO_DATE('1900-01-01', 'YYYY-MM-DD') THEN
			Dbg('Cut Off Time for the Currency is not maintained');
			opSettlementDate := tSettlementDate;
		ELSE
			Dbg('Cut Off Time for the Currency is maintained');
			IF TO_DATE(TO_CHAR(tSettlementDate, 'DD/MM/YYYY') || ' ' || TO_CHAR(sfGetLocalTime(ipModuleID), 'HH24:MI'), 'DD/MM/YYYY HH24:MI') <=
			   TO_DATE(TO_CHAR(tSettlementDate, 'DD/MM/YYYY') || ' ' || TO_CHAR(tCurrencyCutOfftime, 'HH24:MI'), 'DD/MM/YYYY HH24:MI') THEN
				opSettlementDate := tSettlementDate;
				Dbg(' INSIDE AUDF SASA ');
			ELSE
				Dbg(' Currency holiday for ' || ipTransactionCurrency);
				spFmgGetNextWorkDate(tSettlementDate --ipCurrentDate
									,
									 1 --ipNumberOfDays
									,
									 tSettlementDate --opNextWorkingDate
									,
									 opErrorCode --opErrorCode
									,
									 opErrorMessage --opErrorMsg
									,
									 ipModuleID --ipModuleID
									,
									 ipTransactionCurrency --ipEntityId
									,
									 'Y' --ipEntityType
									 );
				Dbg(' tSettlementDate after ccy check ' || tSettlementDate);
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
				--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR1 SFR#19 Salonee :: 11-Apr-2011 :: Start
				Dbg(' Settlement Due date is when cut off time is maintained ----> ' || tSettlementDate);
				IF v_SHR = 'P' THEN
					spFMGGetCalendarDetails(tSettlementDate,
											1 --ipnumberofdayspre
										   ,
											0 --ipnumberofdaysnext
										   ,
											ipModuleID
											--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
											/*
                                                                    , tHoliday
                                                                    , tPreviousWorkDate
                                                                    , tNextWorkDate
                                                                    */,
											opHoliday,
											opPrevWorkingDate,
											opNextWorkingDate
											--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
										   ,
											opErrorCode,
											opErrorMessage,
											ipTransactionCurrency,
											'Y');

					IF opErrorCode <> 'I-SUCCESS' THEN
						RAISE ExitExcep;
					END IF;

					--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 18-Apr-2011 :: Start
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
					--IF tPreviousWorkDate < newTxnDate THEN
					IF opPrevWorkingDate < newTxnDate THEN
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
						tSettlementDate := newTxnDate;
					ELSE
						--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 18-Apr-2011 :: End
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
						--tSettlementDate := tPreviousWorkDate;
						tSettlementDate := opPrevWorkingDate;
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
					END IF; --FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR2 SFR#1 Salonee :: 18-Apr-2011
					Dbg(' Previous date is ----> ' || tSettlementDate);
				END IF;
				--FCIS 6.5 IFS-ORA138 :: HSBC_LUX_2A :: ITR1 SFR#19 Salonee :: 11-Apr-2011 :: End
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
			END IF;
		END IF;

	END IF;
	--Raman Ends Changes on 02-May-2006 - HSBC - FCIS6.3 -PWT3.9
	Dbg(' INSIDE AUDF SASA2 ');


	--If tSettlementDate is less than Transaction Date then it is setup issue, not system issue
	/*
	If tSettlementDate < pkActualTransactionDate Then
		tSettlementDate := pkActualTransactionDate;
	End If;
	*/

	/* ASSIGN THE VARIABLES TO THE O/P VARIABLES  */
	opSettlementDate := tSettlementDate;
	--Prakash@FCIS9.1 - Spot AND Forward FX Rate - 22/03/2010 - Start
	--opFXDealDate  := ipTransactionDate;
	opFXDealDate  := pkActualTransactionDate;
	--opFXValueDate := ipTransactionDate;
	opFXValueDate := pkActualTransactionDate;

	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #253 :: Joseph R K :: 12-Sept-16 :: Start
	Dbg('PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM---->'||PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM);
	IF Nvl(PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM, '#') = 'B' THEN
		pkgTxnBll_custom.pkgBulkTxnSettlDueDate := opSettlementDate;
	END IF;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #253 :: Joseph R K :: 12-Sept-16 :: End
	Dbg('pkgTxnBll_custom.pkgBulkTxnSettlDueDate---->'||pkgTxnBll_custom.pkgBulkTxnSettlDueDate); --Added Siva
	--FCIS_12.4.0.0.0$HSBCHK_R13_CDSC :: Pooja Yadav :: 26-Mar-2020 :: Starts
	DBG('PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.TransactionType:'||PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.TransactionType);
	DBG('PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.REFTYPE:POOJA'||PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.REFTYPE);
	
	IF PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.TransactionType='02' AND PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.RefType = 'PS' THEN
	dbg('ps in check');
		BEGIN 
						
			SELECT B.CDSCCONVOPTION, C.SETTLEMENTDATE
			INTO tCDSCCONVOPTION,tpcdscSETTLEMENTDATE
			FROM FundDemoGraphicsTbl A , FUNDCUSTOMINFOTBL_CUSTOM  B,CONSOLIDATEDTXNTBL  C
			WHERE A.FUNDID = B.FundID
			AND A.RuleEffectiveDate = B.RuleEffectiveDate
			AND A.LATESTRULE <> 0
			AND A.Auth_Stat = 'A'
			AND C.FUNDID = A.FUNDID
			AND C.FUNDID = B.FUNDID
			AND REFERENCENUMBER =PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.REFERENCENUMBER
			AND TRANSACTIONTYPE = '03'
			AND REFTYPE='PS';
		EXCEPTION
			WHEN NO_DATA_FOUND THEN 
				tCDSCCONVOPTION := '';
				tpcdscSETTLEMENTDATE := '';
			WHEN OTHERS THEN
				DBG('WRONG');
		END;
		dbg('tpcdscSETTLEMENTDATE:'||tpcdscSETTLEMENTDATE);
			IF tpcdscSETTLEMENTDATE > opSettlementDate AND NVL(tCDSCCONVOPTION,'~') <> '~' THEN 
				opSettlementDate := tpcdscSETTLEMENTDATE;
			END IF;
	END IF;
	-- SETTLEMENT DATE OF PS IN DERIVED WAS LESSER THAN PSOUT, HENCE DEFAULTING SETTLEMENTDATE SAME AS PS OUT FOR CASES WHEN CDSCCONVOPTION IS NOT BLANK. 
	--FCIS_12.4.0.0.0$HSBCHK_R13_CDSC :: Pooja Yadav :: 26-Mar-2020 :: ends
	BEGIN
	--FCIS_12.4.0.0.0$HSBCHK_R8 :: Thulasiram.s ::  28-nov-2018  :: FCIS124000HSBCHKR8-346 :: Start 
	/*Moving code to above as the forward FX is impacting the FX Value Date changes*/
	DBG('IPFUNDID----->'||ipFundID);
	--Pranath@UAT/1365 Changes 10-FEB-21 Starts
	--As per R17_SAR_Funds Changes ,SAR Fund check was replaced with FXVALUEDDAPPLICABLE 
	--SELECT TYPEDESCRIPTION
     --into tDescription
     --FROM fundtypetbl ft
    --where ft.FUNDTYPE = (SELECT FUNDTYPE
                           --FROM FUNDDEMOGRAPHICSTBL f
                          --where f.FUNDID = ipFundID
                            --and f.AUTH_STAT = 'A'
                            --and f.FUNDENABLED <> 0
                            --and f.LATESTRULE <> 0)
     -- and ft.Auth_Stat = 'A';
	 DBG('pkActualTransactionDate -->'||pkActualTransactionDate);
	BEGIN
		SELECT NVL(FXValuedDApplicable,'N')
			INTO tFxValueDateApplicable
		FROM FundCustomInfoTbl_Custom
		WHERE FundID = ipFundID
		AND RuleEffectiveDate =(SELECT 	MAX (RuleEffectiveDate)										
								FROM 	FundDemographicsTbl
								WHERE 	FundID				= ipFundID
								AND 	Once_Auth 			= 'Y' 
								AND 	Record_Stat 		= 'O'
								AND 	RuleEffectiveDate 	<= pkActualTransactionDate);
	EXCEPTION
		WHEN NO_DATA_FOUND THEN 
			tFxValueDateApplicable := 'N';
		WHEN OTHERS THEN
			tFxValueDateApplicable := 'N';
	END;
	DBG('tFxValueDateApplicable -->'||tFxValueDateApplicable);
	--Pranath@UAT/1365 Changes 10-FEB-21 Starts
	--DBG('tDescription: '||tDescription);
	--Pranath@UAT/1365 Changes 10-FEB-21 Ends
	DBG('tPayLagCurr:  '||tPayLagCurr);
	--Pranath@UAT/1365 Changes 10-FEB-21 Starts
	--DBG('UPPER(tDescription)  '||UPPER(tDescription));
	--Pranath@UAT/1365 Changes 10-FEB-21 Ends
	--FCIS_12.4.0.0.0$HSBCHK_R8 :: Thulasiram.s ::  28-nov-2018  :: FCIS124000HSBCHKR8-346 :: End

		--Neha Angrish@FCIS12.1 R4 - Forward FX changes 12-sep-2017 - Start
		--IF tFWDFXRATE <> 0		
		IF tFWDFXRATE <> 'N' 
		--Neha Angrish@FCIS12.1 R4 - Forward FX changes 12-sep-2017 - End
		--Pranath@UAT/1365 Changes 10-FEB-21 Starts
		--AND UPPER(tDescription) <> 'SAR FUND'  	--FCIS_12.4.0.0.0$HSBCHK_R8 :: Thulasiram.s ::  28-nov-2018  :: 
		--FCIS124000HSBCHKR8-346 :: Start (impacting the below code)		
		AND tFxValueDateApplicable <> 'Y'
		--Pranath@UAT/1365 Changes 10-FEB-21 Ends
		
		--FCIS_12.4.0.0.0$HSBCHK_R10.2 :Added Reftypes for RSP AND DRSP::Praveen :: 23-July-2019  start
		--AND ipTransactionType IN ('02', '03') AND ipRefType IN ('02', '03', 'PS', 'BT', 'MT', '82') THEN
		AND ipTransactionType IN ('02', '03') AND ipRefType IN ('02', '03', 'PS', 'BT', 'MT', '82','41','45') THEN
		--FCIS_12.4.0.0.0$HSBCHK_R10.2 :Added Reftypes for RSP AND DRSP::Praveen :: 23-July-2019 End
		--FX Deal date would be defaulted with transaction date + allocation lag
		--(by considering the allocation lag calendar basis AND transaction currency holiday).
		--IF the FX deal date is a TBC holiday THEN system would default the next TBC working day.
		FOR eachrec IN c_TxnProcRuleTbl
		LOOP
			tAllocationLag      := NVL(eachrec.AllocationLag, 0);
			tAllocationLagBasis := eachrec.AllocLagCalendarBasis;
		END LOOP;

		IF tAllocationLag > 0 THEN
			-- this is the case of payment lag
			IF tAllocationLagBasis = 'C' THEN
				--this is actual calendar
				--opFXDealDate := ipTransactionDate + tAllocationLag;
				opFXDealDate := pkActualTransactionDate + tAllocationLag;
			ELSE
				IF tAllocationLagBasis = 'S' THEN
					tpEntityID   := 'SYSTEM';
					tpEntityType := 'S';
				ELSIF tAllocationLagBasis = 'F' THEN
					tpEntityID   := ipFundID;
					tpEntityType := 'F';
				END IF;

				--GET NEXT WORK DATE CALL based on the lag basis

				dbg(' - Date Txn Date ----> ' || ipTransactionDate);
				dbg(' tAllocationLag  ----> ' || tAllocationLag);

				spFmgGetNextWorkDate(--ipTransactionDate --ipCurrentDate
									pkActualTransactionDate --ipCurrentDate
									,
									 tAllocationLag --ipNumberOfDays
									,
									 opFXDealDate --opNextWorkingDate
									,
									 opErrorCode --opErrorCode
									,
									 opErrorMessage --opErrorMsg
									,
									 ipModuleID --ipModuleID
									,
									 tpEntityID --ipEntityId
									,
									 tpEntityType --ipEntityType
									 );

				IF opErrorCode <> 'I-SUCCESS' THEN
					RAISE ExitExcep;
				END IF;

				dbg(' AllocationLag - Date based on lag basis ----> ' || opFXDealDate);
			END IF;

			spFMGGetCalendarDetails(opFXDealDate,
									1,
									1,
									ipModuleId,
									opHoliday,
									opPrevWorkingDate,
									opNextWorkingDate,
									opErrorCode,
									opErrorMessage,
									ipTransactionCurrency,
									'Y');

			IF opErrorCode <> 'I-SUCCESS' THEN
				RAISE ExitExcep;
			ELSIF opHoliday <> 0 THEN
				dbg('Settlement Date should be TBC working day');
				opFXDealDate := opNextWorkingDate;
			END IF;
		END IF;

		--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT2 R5 :: #693 :: Tanmay :: 05-Jan-2018 :: Start
		-- This has to be here because the user might just change the deal date and not the value date so .........
		IF pkgTxnBll_Custom.pkgFxDealDate IS NOT NULL AND opFXDealDate<>pkgTxnBll_Custom.pkgFxDealDate AND pkgTxnBll_Custom.pkgFxDealDate>=pkActualTransactionDate THEN
			opFXDealDate:=NVL(pkgTxnBll_Custom.pkgFxDealDate,opFXDealDate);
		END IF;
		--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT2 R5 :: #693 :: Tanmay :: 05-Jan-2018 :: END

		--System derived settlement date would be defaulted to FX Value date.
		--IF the system derived FX value date is less than FX deal date THEN FX deal date would be defaulted to FX value date.
		opFXValueDate := Greatest(opSettlementDate, opFXDealDate);
		dbG('WHAT IS hAPPENING:--'||opFXValueDate);

		--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT2 R5 :: #693 :: Tanmay :: 05-Jan-2018 :: Start
		--We are overwrting the date here because on Enrich if the user does not like the day he might change it but it cannot impact the business logic that is why we are checking so many condition.
		IF pkgTxnBll_Custom.pkgFxValueDate IS NOT NULL AND opFXValueDate<>pkgTxnBll_Custom.pkgFxValueDate AND pkgTxnBll_Custom.pkgFxValueDate>=opFXDealDate AND pkgTxnBll_Custom.pkgFxValueDate>=pkActualTransactionDate	THEN
			opFXValueDate:=NVL(pkgTxnBll_Custom.pkgFxValueDate,opFXValueDate);
		END IF;
		--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT2 R5 :: #693 :: Tanmay :: 05-Jan-2018 :: END

		--Harish@UAT/1124 Changes 24-JUL-20 Starts
		--Introduced a new schema controlled AMC parameter named BSFORWARDFX and enabled it for AMC FMHKJPM which belongs to BS. 
		--When this is enabled then FXDEALDATE will always be TRANSACTIONDATE. When this is disabled the existing logic would be applicable.
		DBG('OFSHK 1.opFXDealDate: ' || opFXDealDate);
		DBG('OFSHK 1.tAMCID: ' || tAMCID);
		DBG('OFSHK 1.tBSFORWARDFX: ' || tBSFORWARDFX);	
		DBG('OFSHK 1.pkActualTransactionDate: ' || pkActualTransactionDate);	
		DBG('OFSHK 1.Before opFXValueDate: ' || opFXValueDate);	
		pkgCustomUtils_Custom.spCmnCheckClientCtryAMC('BSFORWARDFX',tAMCID,tBSFORWARDFX);													
		IF tBSFORWARDFX <> 0 THEN
		DBG('OFSHK Inside BSFORWARDFX check since it is true in CLIENTCTRYAMCTBL_CUSTOM.FUNCTIONCODE = BSFORWARDFX');
		opFXValueDate := Greatest(opSettlementDate, pkActualTransactionDate);
		END IF;
		DBG('OFSHK 1.After opFXValueDate: ' || opFXValueDate);
		--Harish@UAT/1124 Changes 24-JUL-20 Ends
	
	END IF;
	--Prakash@FCIS9.1 - Spot AND Forward FX Rate - 22/03/2010 - End
	
	--Tarun@HSBC UAT/368 Changes 07-Jun-2018 Start
	pkgTransactionBll_h_Custom.pkg_BBSettlementDate :='';
	IF NVL(PKGTRANSACTIONBLL.PKGTXNADDINFO.CALLEDFROM,'~') = 'S' AND NVL(ipRefType,'~') ='BB' AND NVL(ipTransactionType,'~') ='02' AND opSettlementDate Is Not Null THEN
		pkgTransactionBll_h_Custom.pkg_BBSettlementDate := opSettlementDate;
		DBG('pkgTransactionBll_h_Custom.pkg_BBSettlementDate:: '||pkgTransactionBll_h_Custom.pkg_BBSettlementDate);
	END IF;
	--Tarun@HSBC UAT/368 Changes 07-Jun-2018 End
	--FCIS_12.4.0.0.0$HSBCHK_R8 :: SAMEER 10-SEP-2018  :: <Derivation of FX Value Date For SAR FUND> :: START
	--FCIS_12.4.0.0.0$HSBCHK_R8 :: Thulasiram.s ::  28-nov-2018  :: FCIS124000HSBCHKR8-346 :: Start 
	/*Moving the below code to above as the forward FX is impacting the below changes*/
	-- BEGIN
	-- DBG('IPFUNDID----->'||ipFundID);
	
	-- SELECT TYPEDESCRIPTION
     -- into tDescription
     -- FROM fundtypetbl ft
    -- where ft.FUNDTYPE = (SELECT FUNDTYPE
                           -- FROM FUNDDEMOGRAPHICSTBL f
                          -- where f.FUNDID = ipFundID
                            -- and f.AUTH_STAT = 'A'
                            -- and f.FUNDENABLED <> 0
                            -- and f.LATESTRULE <> 0)
      -- and ft.Auth_Stat = 'A';
	-- DBG('tDescription: '||tDescription);
	-- DBG('tPayLagCurr:  '||tPayLagCurr);
	--FCIS_12.4.0.0.0$HSBCHK_R8 :: Thulasiram.s ::  28-nov-2018  :: FCIS124000HSBCHKR8-346 :: End
	--Pranath@UAT/1365 Changes 10-FEB-21 Starts	
	--If ipTransactionType IN ('02') AND UPPER(tDescription)='SAR FUND' 
	IF ipTransactionType IN ('02') AND tFxValueDateApplicable = 'Y' 
	--Pranath@UAT/1365 Changes 10-FEB-21 Ends
	--FCIS_12.4.0.0.0$HSBCHK_R8  :: Thulasiram.s :: IUT1#210 :: 07-nov-2018 - Start
	AND ipRefType IN ('02')
	--FCIS_12.4.0.0.0$HSBCHK_R8  :: Thulasiram.s :: IUT1#210 :: 07-nov-2018 - End
	THEN
	dbg('Coming Inside tFxValueDateApplicable For MaxClearingPeriod-->');
	--Pranath@UAT/1365 Changes 10-FEB-21 Ends	
		SELECT MaxClearingPeriod
			INTO tMaxClearingPeriod
			FROM ModeOfPaymentTbl
		WHERE SubPaymentMode = ipSubPaymentMode;
		SELECT f.fundbasecurrency
			INTO tFundbaseccy
			FROM Funddemographicstbl f
		WHERE f.fundid = ipFundID
			and f.AUTH_STAT = 'A'
			and f.FUNDENABLED <> 0
			and f.LATESTRULE <> 0;
		DBG('tMaxClearingPeriod-------->'||tMaxClearingPeriod);
		--FCIS_12.4.0.0.0$HSBCHK_R8  :: Thulasiram.s :: IUT1#119 :: 23-oct-2018 - Start
		tpTempFxValDate := opFXValueDate;
		--FCIS_12.4.0.0.0$HSBCHK_R8 :: Thulasiram.s ::  25-dec-2018  :: FCIS124000HSBCHKR8-401 :: Start
		--Get default eligible fx value date
		 spFmgGetNextWorkDate(opFXValueDate, --opFXValueDate,
							tMaxClearingPeriod+1, --ipNumberOfDays
							tpTempFxValDate, --opNextWorkingDate
							opErrorCode, --opErrorCode
							opErrorMessage, --opErrorMsg
							ipModuleID, --ipModuleID
							ipTransactionCurrency, --ipTransactionCurrency
							'S' --ipEntityType
							);
		--The difference in number of days
		tholidaydays := tpTempFxValDate - opFXValueDate;
		DBG('tpTempFxValDate---->'||tpTempFxValDate);

		tpTempFxValDate := opFXValueDate;

		FOR i IN 1..tholidaydays + 1 LOOP
			DBG('tpTempFxValDate-------->'||tpTempFxValDate);
			IF TRIM(TO_CHAR(tpTempFxValDate,'day')) NOT IN ('saturday','sunday') THEN
				IF sfFmgISHoliday(TO_CHAR(tpTempFxValDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y') THEN
					tHolidayCount := tHolidayCount + 1;
				ELSIF sfFmgISHoliday(TO_CHAR(tpTempFxValDate, 'dd/mm/yyyy'), tFundbaseccy, 'Y') THEN
					tHolidayCount := tHolidayCount + 1;
				ELSIF sfFmgISHoliday(TO_CHAR(tpTempFxValDate, 'dd/mm/yyyy'), tPayLagCurr, 'Y') THEN
					tHolidayCount := tHolidayCount + 1;
				END IF;
			END IF;
			tpTempFxValDate := tpTempFxValDate + 1;
		END LOOP;
		--FCIS_12.4.0.0.0$HSBCHK_R8 :: Thulasiram.s ::  25-dec-2018  :: FCIS124000HSBCHKR8-401 :: Start
		
		DBG('tHolidayCount---->'||tHolidayCount);
		tMaxClearingPeriod := tMaxClearingPeriod + tHolidayCount + 1;
		--FCIS_12.4.0.0.0$HSBCHK_R8  :: Thulasiram.s :: IUT1#119 :: 23-oct-2018 - End
		 spFmgGetNextWorkDate(opFXValueDate, --opFXValueDate,
							tMaxClearingPeriod, --ipNumberOfDays
							opFXValueDate, --opNextWorkingDate
							opErrorCode, --opErrorCode
							opErrorMessage, --opErrorMsg
							ipModuleID, --ipModuleID
							ipTransactionCurrency, --ipTransactionCurrency
							'S' --ipEntityType
							);
		tpTempFxValDate := opFXValueDate;
		DBG('tpTempFxValDate---->'||tpTempFxValDate);
		dbg('FUND BASE CURRENCY ---------->'||tFundbaseccy);
		/*Below LOOP will ensure that the FxValue date obtained is neither a Transaction Currency holiday nor a Fund Base Currency Holiday */
		WHILE(1=1)
		LOOP
		DBG('INSIDE SAR FUND LOOP--------- ');
			IF sfFmgISHoliday(TO_CHAR(tpTempFxValDate, 'dd/mm/yyyy'), tFundbaseccy, 'Y') THEN
				spFmgGetNextWorkDate(tpTempFxValDate --ipCurrentDate
									,
									 1 --ipNumberOfDays
									,
									 tpTempFxValDate --opNextWorkingDate
									,
									opErrorCode --opErrorCode
									,
									opErrorMessage --opErrorMsg
									,
									ipModuleID --ipModuleID
									,
									tFundbaseccy --ipEntityId
									,
									'Y' --ipEntityType
									);
				IF opErrorCode <> 'I-SUCCESS' THEN
					DBG('opErrorCode---->'||opErrorCode);
					RAISE ExitExcep;
				END IF;
				dbg(' I am inside the IF cond Voyage2' || TO_CHAR(tpTempFxValDate, 'dd/mm/yyyy'));
			ELSIF sfFmgISHoliday(TO_CHAR(tpTempFxValDate, 'dd/mm/yyyy'), tPayLagCurr, 'Y') THEN
						spFmgGetNextWorkDate(tpTempFxValDate --ipCurrentDate
											,
											1 --ipNumberOfDays
											,
											tpTempFxValDate --opNextWorkingDate
											,
											opErrorCode --opErrorCode
											,
											opErrorMessage --opErrorMsg
											,
											ipModuleID --ipModuleID
											,
											tPayLagCurr --ipEntityId
											,
											'Y' --ipEntityType
											);
						IF opErrorCode <> 'I-SUCCESS' THEN
								DBG('opErrorCode---->'||opErrorCode);
								RAISE ExitExcep;
						END IF;
						dbg(' I am inside the IF cond Voyage3 ' || TO_CHAR(tpTempFxValDate, 'dd/mm/yyyy'));
			ELSIF sfFmgISHoliday(TO_CHAR(tpTempFxValDate, 'dd/mm/yyyy'), ipTransactionCurrency, 'Y') THEN
								spFmgGetNextWorkDate(tpTempFxValDate --ipCurrentDate
													,
													1 --ipNumberOfDays
													,
													tpTempFxValDate --opNextWorkingDate
													,
													opErrorCode --opErrorCode
													,
													opErrorMessage --opErrorMsg
													,
													ipModuleID --ipModuleID
													,
													ipTransactionCurrency --ipEntityId
													,
													'Y' --ipEntityType
													);
								IF opErrorCode <> 'I-SUCCESS' THEN
									DBG('opErrorCode---->'||opErrorCode);
									RAISE ExitExcep;
								END IF;
			ELSE
				dbg(' EXIT ');
				EXIT;
			END IF;
		END LOOP;
		opFXValueDate := tpTempFxValDate;
	END IF;
	EXCEPTION
	  WHEN NO_DATA_FOUND THEN
        Dbg('EXCEPTION in Derivation of FX Value Date For SAR FUND');
	  WHEN OTHERS THEN
		Dbg('EXCEPTION in Derivation of FX Value Date For SAR FUND');
	 		
	END;
	--FCIS_12.4.0.0.0$HSBCHK_R8 :: SAMEER 10-SEP-2018  :: <Derivation of FX Value Date For SAR FUND> :: END
	--Harish@UAT/1124 Changes 24-JUL-20 Starts
	--Introduced a new schema controlled AMC parameter named BSFORWARDFX and enabled it for AMC FMHKJPM which belongs to BS. 
	--When this is enabled then FXDEALDATE will always be TRANSACTIONDATE. When this is disabled the existing logic would be applicable.
	DBG('OFSHK opFXValueDate: ' || opFXValueDate);
	DBG('OFSHK tAMCID: ' || tAMCID);
	DBG('OFSHK tBSFORWARDFX: ' || tBSFORWARDFX);	
	DBG('OFSHK pkActualTransactionDate: ' || pkActualTransactionDate);	
	DBG('OFSHK Before opFXDealDate: ' || opFXDealDate);	
	pkgCustomUtils_Custom.spCmnCheckClientCtryAMC('BSFORWARDFX',tAMCID,tBSFORWARDFX);													
	IF tBSFORWARDFX <> 0 THEN
	DBG('OFSHK Inside BSFORWARDFX check since it is true in CLIENTCTRYAMCTBL_CUSTOM.FUNCTIONCODE = BSFORWARDFX');
	opFXDealDate := pkActualTransactionDate;
	END IF;
	DBG('OFSHK After opFXDealDate: ' || opFXDealDate);
	--Harish@UAT/1124 Changes 24-JUL-20 Ends
	dbg('*********************************************************************************************END spCmnGetSettlementDt_h_Custom**********************************************************************************************');
	dbg('opSettlementDate:'||opSettlementDate);
	opErrorCode    := 'I-SUCCESS';
	opErrorNumber  := 20056;
	opErrorMessage := 'SUCCESSFULY RETURN';
	RETURN;

EXCEPTION

	WHEN ExitExcep THEN
		--Harish@UAT/1124 Changes 24-JUL-20 Starts
		DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
		DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);			
		--Harish@UAT/1124 Changes 24-JUL-20 Ends	
		RETURN;
	WHEN OTHERS THEN
		Dbg('When others of spCmnGetSettlementDt_h_Custom: ' || DBMS_UTILITY.format_error_backtrace);
		opErrorCode    := 'E-SQLERR';
		opErrorNumber  := 20058;
		opErrorMessage := substr(SQLERRM, 100);
		--Harish@UAT/1124 Changes 24-JUL-20 Starts
		DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
		DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);			
		--Harish@UAT/1124 Changes 24-JUL-20 Ends
		RETURN;
END spCmnGetSettlementDt_h_Custom;
/