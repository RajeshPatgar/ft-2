CREATE OR REPLACE PROCEDURE spFmgGenSwioldnewmny_h_Custom
(
 ipKeyString        IN spResultTbl.KeyString%TYPE,
 ipModuleID         IN ConsolidatedTxnTbl.ModuleID%TYPE,
 ipAppDate          IN ConsolidatedTxnTbl.TransactionDate%TYPE,
 ipFundID           IN ConsolidatedTxnTbl.FundID%TYPE DEFAULT NULL,
 ipTxnNum           IN ConsolidatedTxnTbl.TransactionNumber%TYPE DEFAULT NULL,
 ipGOOrNot          IN NUMBER DEFAULT NULL,
 ipNetAmtInFBCcy    IN ConsolidatedTxnTbl.NetAmtInFBCcy%TYPE DEFAULT NULL,
 ipSourceEntityid   IN ConsolidatedTxnTbl.SourceEntityID%TYPE := NULL

)
IS
  /***************************************************************************
    **
    **  This source is part of the Oracle FLEXCUBE Investor Services Software System
    **  AND is copyrighted by Oracle Financial Services Software Limited.
    **
    **  All rights reserved.  No part of this work may be reproduced,
    **  stored in a retrieval system, adopted or transmitted in any form or
    **  by any means, electronic, mechanical, photographic, graphic,
    **  optic recording or otherwise, translated in any language or
    **  computer language, without the prior written permission of
    **  Oracle Financial Services Software Limited.
    **
    **  Oracle Financial Services Software Limited.
    **  10-11, SDF I, SEEPZ, Andheri (East),
    **  Mumbai - 400 096.
    **  India
    **
    **  Copyright © 1995 - 2017 Oracle Financial Services Software Limited.
    **
    ****************************************************************************
    ** File Name            : spFmgGenPseudoSwitch_h_Custom.sql
    ** Procedure Name       : spFmgGenPseudoSwitch_h_Custom
    **
    ** Description          : To create Additional Transaciton for Parking Money Pseudo Switch.
    **
    ** Written by           : Ahamed Meeran
    ** Date of creation     : 13/10/2017

    ****************************************************************************/
    tRestrictedAMCs PARAMSTBL.PARAMTEXT%TYPE;

  CURSOR c_PseudoSwitch IS
    SELECT a.TransactionNumber,
         a.TransactionDate,
         a.AgentCode,
         a.BranchCode,
         a.FundID,
         a.UnitHolderID,
         a.ReferenceNumber,
         a.TransactionCurrency,
         a.PolicyNumber,
         a.ProductID,
         a.CIFNumber,
         a.SubscriptionFundID,
         a.SubscriptionPriceBasis,
         a.FromPriceDate,
         a.SettlementDate,
         d.InternalRefCode,
         d.CampaignCode,
         a.RefType,
         a.TransactionType,
         a.SettlementAmtInFBCcy,
         a.TransactionMode,
         a.PercentApplied,
         a.CommunicationMode,
         a.PriceCurrency,
         a.SettlementAmtInPRCcy,
         d.TOBID,
         d.SubscriptionTOBID,
         a.DealingDate,
         d.OverrideSwitchInPriceDate,
         a.unitsapplied,
		 --SHAZIA :: TAO :: BSTA-7533 :: Only one switch out transaction would be created if there is not sufficient unit balance  :: 03-April-2024 :: START
		 a.orderreceiveddate,
		 a.orderreceivedtime,
		 a.orderrecdtimezone,
		 --SHAZIA :: TAO :: BSTA-7533 :: Only one switch out transaction would be created if there is not sufficient unit balance  :: 03-April-2024 :: END
		 --MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
		 a.Tofundid, 
		 a.OverrideExchangeRate,
		 a.ExchangeRateStatus,
		 a.EXCHANGERATEAPPLIED,
		 a.EXCHANGERATESERIALNO,
		 a.ExchangeRateOverriden,
		 --MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
		 --FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  :: 6/JUL/2020 STARTS
		 --FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  ::  10-JUL-2020:: Start
		 --MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
		 --DECODE(d.switchoutagepref,'O','N','O') AS switchoutagepref,
		 DECODE(NVL(d.switchoutagepref,'~'),'O','N','~','','O') AS switchoutagepref,
		 --MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
		 -- TAO :: Khushi :: GDTA-13782 :: 31-MAR-2025 :: STARTS
		 --DECODE(d.classify_inflow_money,'O','N','O') AS classify_inflow_money
		 d.classify_inflow_money
		 -- TAO :: Khushi :: GDTA-13782 :: 31-MAR-2025 :: ENDS
		 --FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  ::  10-JUL-2020:: ENDS
		 --FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  :: 6/JUL/2020 ENDS
    FROM ConsolidatedTxnTbl a, ConsolidatedTxnTbl_Custom d , GENERALOPERATINGRULESTBL G , FUNDDEMOGRAPHICSTBL F
    WHERE a.TransactionNumber = d.TransactionNumber(+)
	   AND a.FundID = NVL(ipFundID, a.FundID)
	   AND a.transactionmode = 'U'
       --MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
       --AND a.TransactionType = '03' 
       --AND a.RefType IN ('PS', 'LS','03')
	   AND ((a.TransactionType = '03' AND a.SubscriptionFundID IS NOT NULL AND a.RefType IN ('PS', 'LS','03'))
	   -- TAO :: Khushi :: GDTA-13782 :: 31-MAR-2025 :: STARTS
	   --OR (a.TransactionType = '04' AND a.ToFundID IS NOT NULL AND a.RefType IN ('04')))
       OR (a.TransactionType = '04' AND a.ToFundID IS NOT NULL AND a.RefType IN ('04', '54', 'FM')))
	   -- TAO :: Khushi :: GDTA-13782 :: 31-MAR-2025 :: ENDS
	   --MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
       AND a.Transactiondate <= ipAppDate
       AND a.DateAlloted IS NULL
       AND a.OldTransactionNumber IS NULL
       --MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
       --AND a.SubscriptionFundID IS NOT NULL
       --MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
       AND a.TransactionNumber = NVL(ipTxnNum, a.TransactionNumber)
       AND A.SourceEntityID = NVL(ipSourceEntityid, A.SourceEntityID)
       AND INSTR(Nvl(tRestrictedAMCs,'~'), a.SourceEntityID) = 0
       AND G.FUNDID = F.FUNDID
       AND G.RULEEFFECTIVEDATE = F.RULEEFFECTIVEDATE
       AND G.FUNDID = NVL(ipFundID, G.FundID)
       AND G.MMFFUND <> 0
    UNION
    SELECT t.KeyString AS TransactionNumber,
         t.TransactionDate,
         t.AgentCode,
         t.BranchCode,
         t.FundID,
         t.UnitHolderID,
         t.ReferenceNumber,
         t.TransactionCurrency,
         t.PolicyNumber,
         t.ProductID,
         t.CIFNumber,
         t.SubscriptionFundID,
         t.SubscriptionPriceBasis,
         t.FromPriceDate,
         t.SettlementDate,
         NULL,
         NULL,
         t.RefType,
         t.TransactionType,
         NVL(ipNetAmtInfbCcy, 0) AS SettlementAmtInFBCcy,
         t.TransactionMode,
         t.PercentApplied,
         t.CommunicationMode,
         t.PriceCurrency,
         t.SettlementAmtInPRCcy,
         NULL,
         NULL,
         t.DealingDate,
         'N' AS OverrideSwitchInPriceDate,
         t.unitsapplied,
		 --SHAZIA :: TAO :: BSTA-7533 :: Only one switch out transaction would be created if there is not sufficient unit balance  :: 03-April-2024 :: START
		 t.orderreceiveddate,
		 t.orderreceivedtime,
		 t.orderrecdtimezone,
		 --SHAZIA :: TAO :: BSTA-7533 :: Only one switch out transaction would be created if there is not sufficient unit balance  :: 03-April-2024 :: END
		 --MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
		 t.Tofundid, 
		 t.OverrideExchangeRate,
		 t.ExchangeRateStatus,
		 t.EXCHANGERATEAPPLIED,
		 t.EXCHANGERATESERIALNO,
		 t.ExchangeRateOverriden,
		 --MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
		 --FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  :: 6/JUL/2020 STARTS
		 NULL,
		 NULL
		 --FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  :: 6/JUL/2020 ENDS
      FROM ConsolidatedTxnTempTbl t
     WHERE t.KeyString = ipTxnNum
       AND INSTR(NVL(tRestrictedAMCs,'~'), t.SourceEntityID) = 0
    UNION
    SELECT c.TransactionNumber,
         c.TransactionDate,
         c.AgentCode,
         c.BranchCode,
         c.FundID,
         c.UnitHolderID,
         c.ReferenceNumber,
         c.TransactionCurrency,
         c.PolicyNumber,
         c.ProductID,
         c.CIFNumber,
         c.SubscriptionFundID,
         c.SubscriptionPriceBasis,
         c.FromPriceDate,
         c.SettlementDate,
         e.InternalRefCode,
         e.CampaignCode,
         c.RefType,
         c.TransactionType,
         ipNetAmtInfbCcy AS SettlementAmtInFBCcy,
         c.TransactionMode,
         c.PercentApplied,
         c.CommunicationMode,
         c.PriceCurrency,
         c.SettlementAmtInPRCcy,
         e.TOBID,
         e.SubscriptionTOBID,
         c.DealingDate,
         e.OverrideSwitchInPriceDate,
         c.unitsapplied,
		 --SHAZIA :: TAO :: BSTA-7533 :: Only one switch out transaction would be created if there is not sufficient unit balance  :: 03-April-2024 :: START
		 c.orderreceiveddate,
		 c.orderreceivedtime,
		 c.orderrecdtimezone,
		 --SHAZIA :: TAO :: BSTA-7533 :: Only one switch out transaction would be created if there is not sufficient unit balance  :: 03-April-2024 :: END
		 --MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
		 c.Tofundid,
		 c.OverrideExchangeRate,
		 c.ExchangeRateStatus,
		 c.EXCHANGERATEAPPLIED,
		 c.EXCHANGERATESERIALNO,
		 c.ExchangeRateOverriden,
		 --MEGHA :: TAO :: Parking money :: 13-08-2024 :: END 
		 --FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  :: 6/JUL/2020 STARTS
		 --FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  ::  10-JUL-2020:: Start
		 --MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
		--DECODE(e.switchoutagepref,'O','N','O') AS switchoutagepref,
		DECODE(NVL(e.switchoutagepref,'~'),'O','N','~','','O') AS switchoutagepref,
		--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
		-- TAO :: Khushi :: GDTA-13782 :: 31-MAR-2025 :: STARTS
		--DECODE(e.classify_inflow_money,'O','N','O') AS classify_inflow_money
		e.classify_inflow_money
		-- TAO :: Khushi :: GDTA-13782 :: 31-MAR-2025 :: ENDS
		--FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  ::  10-JUL-2020:: Start
		 --FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  :: 6/JUL/2020 ENDS
      FROM ConsolidatedTxnTbl c, ConsolidatedTxnTbl_Custom e
     WHERE c.TransactionNumber = e.TransactionNumber(+)
       AND c.TransactionNumber = ipTxnNum
       AND INSTR(Nvl(tRestrictedAMCs,'~'), c.SourceEntityID) = 0;
       
    tTxnNumber ConsolidatedTxnTbl.TransactionNumber%TYPE;

  CURSOR c_Pseudosub(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE, p_ReferenceNumber IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
    SELECT *
      FROM PseudoSwitchDetailsTbl
     WHERE FundID = p_FundID
       AND ReferenceNumber = p_ReferenceNumber;

  CURSOR c_PseudoLoadOverrideInfo(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE, p_ReferenceNumber IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
    SELECT *
      FROM PseudoSwitchDetailsTbl_Lovd
     WHERE FundID = p_FundID
       AND ReferenceNumber = p_ReferenceNumber
     ORDER BY ChangeValue;

  CURSOR c_PseudoLoadDerOverrideInfo(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE, p_ReferenceNumber IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
    SELECT *
      FROM PseudoSwitchDetailsTbl_DerLovd
     WHERE FundID = p_FundID
       AND ReferenceNumber = p_ReferenceNumber;

  CURSOR c_TxnCurrency(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE) IS
    SELECT FundBaseCurrency
      FROM FundDemoGraphicsTbl
     WHERE FundID = p_FundID
       AND Auth_Stat = 'A'
       AND LatestRule <> 0;

   -- UnSettled Trades
  CURSOR cur_TxnProcessingRules(FundID_In IN ConsolidatedTxnTbl.FundID%TYPE) IS
    SELECT a.LinkToUnSettledInflows
      FROM TxnProcessingRulesTbl a, FundDemoGraphicsTbl b
     WHERE a.FundID = FundID_In
       AND b.Auth_Stat = 'A'
       AND a.TransactionType = '03'
       AND b.LatestRule <> 0
       AND a.RuleEffectiveDate = b.RuleEffectiveDate
       AND b.Record_Stat = 'O'
       AND b.Once_Auth = 'Y'
       AND a.FundID = b.FundID;

  CURSOR cur_TxnSettled(TransactionNumber_In IN ConsolidatedTxnTbl.TransactionNumber%TYPE, Fundid_In IN ConsolidatedTxnTbl.FundID%TYPE, Unitholderid_In IN ConsolidatedTxnTbl.UnitHolderID%TYPE) IS
    SELECT Settled
      FROM UHBalLedgerTbl
     WHERE TransactionNumber = TransactionNumber_In
       AND FundID = Fundid_In
       AND UnitHolderID = Unitholderid_In;

    tAFSSpecific ClientCtryTbl.FunctionApplicable%TYPE;

  CURSOR cur_TxnDetails(TransactionNumber_In IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
    SELECT * FROM TxnDetailsTbl WHERE TransactionNumber = TransactionNumber_In;

    tblnRoundTruncate BOOLEAN := TRUE;

  CURSOR cur_MMFFund(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE) IS
    SELECT MMFFund
      FROM FundDemoGraphicsTbl a, GeneralOperatingRulesTbl b, IncomeDistributionRuleTbl c
     WHERE a.FundID = p_FundID
       AND a.LatestRule <> 0
       AND b.FundID = a.FundID
       AND a.Record_Stat = 'O'
       AND a.Once_Auth = 'Y'
       AND b.RuleEffectiveDate = a.RuleEffectiveDate
       AND c.FundID = a.FundID
       AND c.RuleEffectiveDate = a.RuleEffectiveDate
       AND c.PayDividendDuringRed = 2;

    tMMFFund                        GeneralOperatingRulesTbl.MMFFund%TYPE;
    tRedConfCount                   PLS_INTEGER;
    tFromFundBaseCcy                CurrencyTbl.currencycode%TYPE;
    tToFundBaseCcy                  CurrencyTbl.currencycode%TYPE;
    tstrRateType                    VARCHAR2(1);
    tstrBuySRCSerialNo              ExchangeRateTbl.SerialNumber%TYPE;
    tstrSellSRCSerialNo             ExchangeRateTbl.SerialNumber%TYPE;
    tstrDerivedSRCSerialNo          ExchangeRateTbl.SerialNumber%TYPE;
    tstrErrorProc                   spResultTbl.ProcedureName%TYPE;
    tUHBankDetailsRec               UHBankDetailsTbl%ROWTYPE;
    pCount                          NUMBER := 0;
    tClearingTblRec                 ClearingTbl%ROWTYPE;
    pkCount                         NUMBER := 0;
    tTxnInErrorCounter              NUMBER := 0;
    tholiday                        NUMBER := 0;
    tpreviousworkdate               DATE;
    tnextworkdate                   DATE;
    tTransactionDate                DATE;
    tDistributorInstallation        NUMBER;
    tUHAccountType                  UnitholderInfoTbl.UHAccountType%TYPE;
    opErrorCode                     Spresulttbl.ErrorCode%TYPE := NULL;
    opErrorNumber                   Spresulttbl.ErrorNumber%TYPE := NULL;
    opErrorMsg                      Spresulttbl.Description%TYPE := NULL;
    opErrorTable                    Spresulttbl.TableName%TYPE := NULL;
    opErrorProc                     Spresulttbl.Procedurename%TYPE := NULL;
    RetNext                         EXCEPTION;
    BODExcep                        EXCEPTION;
    tKeyString                      spResultTbl.KeyString%TYPE := ipKeyString;
    tLinkedUnSettledInflow          TxnProcessingRulesTbl.LinkToUnSettledInflows%TYPE;
    tTxnSettled                     UHBalLedgerTbl.Settled%TYPE;
    pkgError                        SpResultTbl%ROWTYPE;
    l_utdtxn04                      pkgTransactionBll.ty_TxnType;
    l_utdtxn04_Custom               pkgTxnBll_Custom.ty_TxnType;
    tToCcyNoOfDec                   CurrencyTbl.NoOfDecimals%TYPE;
    tToCcyRoundTrunc                CurrencyTbl.RoundOffTruncate%TYPE;
    truleeffectivedate              Txnprocessingrulestbl.RuleEffectiveDate%TYPE;
    tDraweeBankCode                 TxnSettlementTbl.DraweeBankCode%TYPE := NULL;
    tTransferBranchCode             TxnSettlementTbl.TransferBranchCode%TYPE := NULL;
    tTransferAccountType            TxnSettlementTbl.TransferAccountType%TYPE := NULL;
    tTransferAccountNumber          TxnSettlementTbl.TransferAccountNumber%TYPE := NULL;
    tTransferAccountCurrency        TxnSettlementTbl.TransferAccountCurrency%TYPE := NULL;
    tTransferAccountHolderName      TxnSettlementTbl.TransferAccountHolderName%TYPE := NULL;
    tPaymentType                    TxnSettlementTbl.PaymentType%TYPE := NULL;
    tCount                          NUMBER(5) := 0;
    tAgentCode                      TxnIntermediaryTbl.EntityID%TYPE;
    tPseudoSwitchDetailsTbl         PseudoSwitchDetailsTbl%ROWTYPE;
    tPseudoCmnPriceDt               ClientCtryTbl.FunctionApplicable%TYPE;
    opGenOprRulesRec                GeneralOperatingRulesTbl%ROWTYPE;
    opTxnProcessingRules            TxnProcessingRulesTbl%ROWTYPE;
	--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Start
    --tDefaultSettlmentDet            FundAddinfotbl.Otherinfo1%TYPE;
	tDefaultSettlmentDet            FundCustomInfoTbl_Custom.DefaultPaymentDetlSwitchOutFnd%TYPE;
	--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: End
    tPaidDate                       TxnSettlementTbl.PaidDate%TYPE;
    tSettlementDueDate              TxnSettlementTbl.SettlementDueDate%TYPE;
    tPaymentDate                    TxnSettlementTbl.PaymentDate%TYPE;
    tAutoSettlement                 TxnSettlementTbl.AutoSettlement%TYPE;
    tAMHKSPECNODEFT                 ClientCtryTbl.FunctionApplicable%TYPE;
    tSwitchLag                      PseudoSwitchLagDetTbl.SwitchLag%TYPE := 0;
    tCalendarBasis                  PseudoSwitchLagDetTbl.CalendarBasis%TYPE;
    tPSLagOption                    PseudoSwitchLagDetTbl.PSLagOption%TYPE;
	tDateDerivationBasic 			PseudoSwitchLagHdrTbl_Custom.DerivationIndicator%Type;
    tHolidayentitytype              VARCHAR2(1);
    tHolidayentityId                EntityBaseTbl.EntityID%TYPE;
    tForwardPricing                 SpecificFundPriceDateSetupTbl.ForwardPricing%TYPE;
    tPSInPriceAfterPsOut            ClientCtryTbl.FunctionApplicable%TYPE;
    tPSOutPriceDate                 DATE;
    tValidprice                     VARCHAR2(1);
    tCurrencyOfExpression           ClientCtryTbl.FunctionApplicable%TYPE;
    tCOEEnabled                     FundDemoGraphicsTbl.COEEnabled%TYPE;
    tCOEApplied                     TxnDetailstbl.COEApplied%TYPE := 0;
    tPriceCurrencyParam             ClientCtryTbl.FunctionApplicable%TYPE := 0;
    pkTOBApplicable                 ClientCtryTbl.FunctionApplicable%TYPE := 0;
    PKGCOUNT                        DEFAULTSTBL.COMMITCOUNTER%TYPE := 0;
    PKGCOMMITCOUNTER                DEFAULTSTBL.COMMITCOUNTER%TYPE;
    TBLRESULT                       BOOLEAN;
    tErrorCode                      SPRESULTTBL.ERRORCODE%TYPE;
    tErrorDesc                      SPRESULTTBL.DESCRIPTION%TYPE;
    opRestriction                   NUMBER;
    tTbl STR_TAB;
    tCountSplit                     NUMBER;
    g_function_id                   VARCHAR2(20);
    g_source                        VARCHAR2(30);
    PkgCommitFlag                   VARCHAR2(1) := 'Y';
    tPSLagDate                      ConsolidatedTxnTbl.FromPriceDate%TYPE := NULL;
    
  CURSOR cur_Allocation(TransactionNumber_In IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
    SELECT PriceDate FROM AllocationTbl WHERE TransactionNumber = TransactionNumber_In;
	
  --MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
  -- TO get load details for normal switch and FM
  CURSOR c_LoadOverrideretInfo(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE, p_TransactionNumber IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
	SELECT *
	  FROM overridereturnvaluestbl
	 WHERE FundID = p_FundID
	  AND TransactionNumber = p_TransactionNumber
	  ORDER BY ChangeValue;
		
  CURSOR c_DerLoadOverrideretInfo(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE, p_TransactionNumber IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
    SELECT *
      FROM derivedoverrideretvaltbl
     WHERE FundID = p_FundID
      AND TransactionNumber = p_TransactionNumber;
  --MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
  
        PROCEDURE dbg(p_msg VARCHAR2) IS
            l_msg VARCHAR2(32767);
        BEGIN
            l_msg := 'spFmgGenSwiOldNewMny_h_Custom ==>' || p_msg;
            Debug.pr_Debug('UT', l_msg);
        END dbg;

        PROCEDURE pr_log_error(p_function_id IN VARCHAR2, p_source VARCHAR2, p_err_code VARCHAR2, p_err_params VARCHAR2) IS
        BEGIN
            cspks_req_utils.pr_log_error(p_source, p_function_id, p_err_code, p_err_params);
        END pr_log_error;

        PROCEDURE spSetLoadOverRideData(ipLoadId      OverrideReturnValuesTbl.LoadId%TYPE,
                                        ipFundID      OverrideReturnValuesTbl.FundID%TYPE,
                                        ipChangeType  OverrideReturnValuesTbl.ChangeType%TYPE,
                                        ipChangeValue OverrideReturnValuesTbl.ChangeValue%TYPE,
                                        ipGroupID     OverrideReturnValuesTbl.GroupID%TYPE
                                       ) IS
        tCount          NUMBER := 0;
        tTemp           NUMBER := 1;
        tPriceBasisLoad NUMBER;
        BEGIN
            IF l_utdtxn04.v_overridereturnvaluestbl.COUNT > 0 THEN
                FOR i IN l_utdtxn04.v_overridereturnvaluestbl.FIRST .. l_utdtxn04.v_overridereturnvaluestbl.LAST
                LOOP
                    IF l_utdtxn04.v_overridereturnvaluestbl(i).LoadId = ipLoadId THEN
                        tTemp := 0;
                    END IF;
                END LOOP;
            END IF;
            BEGIN
                SELECT NVL(PRICEBASISLOAD, 0)
                    INTO tPriceBasisLoad
                FROM Loadtbl
                    WHERE Loadid = ipLoadId
                    AND Record_Stat = 'O'
                    AND Once_Auth = 'Y';
            EXCEPTION
		WHEN NO_DATA_FOUND THEN			   
		tPriceBasisLoad := 0;
                WHEN OTHERS THEN
                tPriceBasisLoad := 0;
            END;
            tCount := l_utdtxn04.v_overridereturnvaluestbl.COUNT + 1;
            IF tPriceBasisLoad = 0 AND tTemp = 1 THEN
                l_utdtxn04.v_overridereturnvaluestbl(tCount).LoadId         := ipLoadId;
                l_utdtxn04.v_overridereturnvaluestbl(tCount).FundID         := ipFundID;
                l_utdtxn04.v_overridereturnvaluestbl(tCount).ChangeType     := ipChangeType;
                l_utdtxn04.v_overridereturnvaluestbl(tCount).ChangeValue    := ipChangeValue;
                l_utdtxn04.v_overridereturnvaluestbl(tCount).GroupID        := ipGroupID;
            END IF;
        EXCEPTION
		WHEN NO_DATA_FOUND THEN
		    ROLLBACK;
		    dbg('ERROR');
		dbg('Error is occured during spSetLoadOverRideData');
		dbg('Error Message is :' || SQLERRM);
		opErrorCode   := 'E-SQLERR';
		opErrorTable  := NULL;
		opErrorMsg    := SUBSTR(SQLERRM, 1, 255);
		opErrorNumber := 20054;
		spInsertResultTbl(opErrorCode, opErrorTable, opErrorMsg, 'spSetLoadOverRideData', ipKeyString, opErrorNumber, NULL);
            WHEN OTHERS THEN
                ROLLBACK;
                dbg('ERROR');
                dbg('Error is occured during spSetLoadOverRideData');
                dbg('Error Message is :' || SQLERRM);
                opErrorCode   := 'E-SQLERR';
                opErrorTable  := NULL;
                opErrorMsg    := SUBSTR(SQLERRM, 1, 255);
                opErrorNumber := 20054;
                spInsertResultTbl(opErrorCode, opErrorTable, opErrorMsg, 'spSetLoadOverRideData', ipKeyString, opErrorNumber, NULL);
                --COMMIT; --Nagaraju B :: FCIS_12.4.0.0.0$HSBCHK_R5 B :: Parking Money Handling Logic ::15_nov-2017
        END spSetLoadOverRideData;

        PROCEDURE spFillLoadOverrideDetails(ipUnitholderID    IN ConsolidatedTxnTbl.UnitHolderID%TYPE,
                                            ipFundID          IN ConsolidatedTxnTbl.FundID%TYPE,
                                            ipCIFNumber       IN ConsolidatedTxnTbl.CIFNumber%TYPE,
                                            ipTransactionDate IN ConsolidatedTxnTbl.TransactionDate%TYPE
                                           ) IS

        FillLoadOverrideErr     EXCEPTION;
        tUHDeal                 pkgTransactionDal.UnitholderDealTblTyp;
        tLoadDetails            pkgTransactionDal.LoadDetailsTblTyp;
        blnUHDealMaintained     BOOLEAN := FALSE;
        tLoadOverRideData       pkgTransactionBll.ty_tb__overridereturnvaluestbl;
        j                       NUMBER := 0;
        tChangeValue            NUMBER := 0;
        Tempidx                 NUMBER := 0;
        BaseReturnValue         NUMBER := 0;
        k                       NUMBER := 0;
        m                       INTEGER:= 0;

        CURSOR cTOB_Loaddetails(pTobid TOBMaintenanceDetTbl_Custom.TobId%TYPE, pLoadID TOBMaintenanceDetTbl_Custom.LoadID%TYPE) IS
            SELECT SlabSeqNo, SlabFromAmount, SlabToAmount, ReturnValue
              FROM TOBMaintenanceDetTbl_Custom
             WHERE TOBID = pTOBID
               AND LoadID = pLoadID;

        BEGIN
            IF l_utdtxn04.v_overridereturnvaluestbl.COUNT > 0 THEN
                dbg('l_utdtxn04.v_overridereturnvaluestbl.COUNT' || l_utdtxn04.v_overridereturnvaluestbl.COUNT);
                FOR i IN l_utdtxn04.v_overridereturnvaluestbl.FIRST .. l_utdtxn04.v_overridereturnvaluestbl.LAST
                LOOP
                    pkgTransactionDal.spGetUnitholderDealForTxns(ipUnitholderID,
                                                                ipCIFNumber,
                                                                ipFundID,
                                                                l_utdtxn04.v_overridereturnvaluestbl(i).GroupID,
                                                                l_utdtxn04.v_overridereturnvaluestbl(i).LoadID,
                                                                ipTransactionDate,
                                                                NULL,
                                                                'F',
                                                                tUHDeal,
                                                                pkgError);
                    IF pkgError.ErrorCode <> 'I-SUCCESS' AND pkgError.ErrorCode <> 'E-NODATA' THEN
                        RAISE FillLoadOverrideErr;
                    END IF;
                    dbg(l_utdtxn04.v_overridereturnvaluestbl(i).LoadID || 'l_utdtxn04.v_overridereturnvaluestbl(i).LoadID');
                    dbg(tUHDeal.COUNT || 'tUHDeal.COUNT');
                    IF tUHDeal.COUNT > 0 THEN
                        blnUHDealMaintained := TRUE;
                    ELSE
                        blnUHDealMaintained := FALSE;
                    END IF;

                    IF l_utdtxn04_Custom.v_constxncustom.TOBID IS NOT NULL THEN
                        k := 0;
                        FOR eachtobrec IN cTOB_Loaddetails(l_utdtxn04_Custom.v_constxncustom.TOBID, l_utdtxn04.v_overridereturnvaluestbl(i).LoadID)
                        LOOP
                            k := k + 1;
                            tLoadDetails(k).SlabSeqNo := eachtobrec.SlabSeqNo;
                            tLoadDetails(k).SlabFromAmount := eachtobrec.SlabFromAmount;
                            tLoadDetails(k).SlabToAmount := eachtobrec.SlabToAmount;
                            tLoadDetails(k).ReturnValue := eachtobrec.ReturnValue;
                            dbg('tLoadDetails(k).SlabSeqNo ' || tLoadDetails(k).SlabSeqNo);
                            dbg('tLoadDetails(k).SlabFromAmount ' || tLoadDetails(k).SlabFromAmount);
                            dbg('tLoadDetails(k).SlabToAmount ' || tLoadDetails(k).SlabToAmount);
                        END LOOP;
                    ELSE
                        pkgTransactionDal.spGetLoadDetailsInfo(l_utdtxn04.v_overridereturnvaluestbl(i).LoadID, tLoadDetails, pkgError);
                    END IF; 
                    IF pkgError.ErrorCode <> 'I-SUCCESS' AND pkgError.ErrorCode <> 'E-NODATA' THEN
                        RAISE FillLoadOverrideErr;
                    END IF;
                    IF tLoadDetails.COUNT > 0 THEN
                        FOR k IN tLoadDetails.FIRST .. tLoadDetails.LAST
                        LOOP
                            dbg('j =' || j);
                            dbg('i =' || i);
                            dbg(l_utdtxn04.v_overridereturnvaluestbl(i).LoadID || 'l_utdtxn04.v_overridereturnvaluestbl(i).LoadID');
                            j := tLoadOverRideData.COUNT + 1;
                            tLoadOverRideData(j).FundID             := l_utdtxn04.v_overridereturnvaluestbl(i).FundID;
                            tLoadOverRideData(j).UnitHolderID       := ipUnitholderID;
                            tLoadOverRideData(j).TransactionDate    := iptransactiondate;
                            tLoadOverRideData(j).LoadID             := l_utdtxn04.v_overridereturnvaluestbl(i).LoadID;
                            tLoadOverRideData(j).SlabSeqNo          := tLoadDetails(k).SlabSeqNo;
                            tLoadOverRideData(j).SlabFromDate       := tLoadDetails(k).SlabFromDate;
                            tLoadOverRideData(j).SlabToDate         := tLoadDetails(k).SlabToDate;
                            tLoadOverRideData(j).SlabFromAmount     := tLoadDetails(k).SlabFromAmount;
                            tLoadOverRideData(j).SlabToAmount       := tLoadDetails(k).SlabToAmount;
                            tLoadOverRideData(j).SlabFromUnits      := tLoadDetails(k).SlabFromUnits;
                            tLoadOverRideData(j).SlabToUnits        := tLoadDetails(k).SlabToUnits;
                            tLoadOverRideData(j).SlabFromDays       := tLoadDetails(k).SlabFromPeriod;
                            tLoadOverRideData(j).SlabToDays         := tLoadDetails(k).SlabToPeriod;
                            tLoadOverRideData(j).FloorValue         := tLoadDetails(k).FloorValue;
                            tLoadOverRideData(j).CeilingValue       := tLoadDetails(k).CeilingValue;
                            tLoadOverRideData(j).GroupID            := l_utdtxn04.v_overridereturnvaluestbl(i).GroupID;

                            IF blnUHDealMaintained THEN
                                Tempidx := 0;
                                IF tUHDeal.COUNT > 0 THEN
                                    FOR l IN tUHDeal.FIRST .. tUHDeal.LAST
                                    LOOP
                                        IF tUHDeal(l).LoadID = l_utdtxn04.v_overridereturnvaluestbl(i).LoadID AND tUHDeal(l).SlabNo = tLoadDetails(k).SlabSeqNo THEN
                                        Tempidx := l;
                                        END IF;
                                    END LOOP;
                                END IF;
                                IF Tempidx <> 0 THEN
                                    BaseReturnValue := tUHDeal(Tempidx).ReturnValue;
                                ELSE
                                    BaseReturnValue := tLoadDetails(k).ReturnValue;
                                END IF;
                            ELSE
                                BaseReturnValue := tLoadDetails(k).ReturnValue;
                            END IF;
                            tLoadOverRideData(j).OriginalReturnValue := BaseReturnValue;
                            tChangeValue := 0;
                            IF l_utdtxn04.v_overridereturnvaluestbl(i).ChangeType IS NULL THEN
                                tChangeValue := BaseReturnValue;
                            ELSIF l_utdtxn04.v_overridereturnvaluestbl(i).ChangeType = 'I' THEN
                                tChangeValue := BaseReturnValue + l_utdtxn04.v_overridereturnvaluestbl(i).ChangeValue;
                            ELSIF l_utdtxn04.v_overridereturnvaluestbl(i).ChangeType = 'D' THEN
                                tChangeValue := BaseReturnValue - l_utdtxn04.v_overridereturnvaluestbl(i).ChangeValue;
                            ELSIF l_utdtxn04.v_overridereturnvaluestbl(i).ChangeType = 'R' THEN
                                tChangeValue := l_utdtxn04.v_overridereturnvaluestbl(i).ChangeValue;
                            END IF;
                            tLoadOverRideData(j).OverridenReturnValue := tChangeValue;
                            tLoadOverRideData(j).ChangeType := l_utdtxn04.v_overridereturnvaluestbl(i).ChangeType;
                            tLoadOverRideData(j).ChangeValue := l_utdtxn04.v_overridereturnvaluestbl(i).ChangeValue;
                            IF pkTOBApplicable <> 0 THEN
                                m := m + 1;
                                l_utdtxn04.v_overridereturnvaluestbl(m).FundID                  := tLoadOverRideData(j).FundID;
                                l_utdtxn04.v_overridereturnvaluestbl(m).UnitHolderID            := tLoadOverRideData(j).UnitHolderID;
                                l_utdtxn04.v_overridereturnvaluestbl(m).LoadID                  := tLoadOverRideData(j).LoadID;
                                l_utdtxn04.v_overridereturnvaluestbl(m).SlabSeqno               := tLoadOverRideData(j).SlabSeqno;
                                l_utdtxn04.v_overridereturnvaluestbl(m).SlabFromDate            := tLoadOverRideData(j).SlabFromDate;
                                l_utdtxn04.v_overridereturnvaluestbl(m).SlabToDate              := tLoadOverRideData(j).SlabToDate;
                                l_utdtxn04.v_overridereturnvaluestbl(m).SlabFromAmount          := tLoadOverRideData(j).SlabFromAmount;
                                l_utdtxn04.v_overridereturnvaluestbl(m).SlabToAmount            := tLoadOverRideData(j).SlabToAmount;
                                l_utdtxn04.v_overridereturnvaluestbl(m).SlabFromUnits           := tLoadOverRideData(j).SlabFromUnits;
                                l_utdtxn04.v_overridereturnvaluestbl(m).SlabToUnits             := tLoadOverRideData(j).SlabToUnits;
                                l_utdtxn04.v_overridereturnvaluestbl(m).SlabFromDays            := tLoadOverRideData(j).SlabFromDays;
                                l_utdtxn04.v_overridereturnvaluestbl(m).SlabToDays              := tLoadOverRideData(j).SlabToDays;
                                l_utdtxn04.v_overridereturnvaluestbl(m).FloorValue              := tLoadOverRideData(j).FloorValue;
                                l_utdtxn04.v_overridereturnvaluestbl(m).CeilingValue            := tLoadOverRideData(j).CeilingValue;
                                l_utdtxn04.v_overridereturnvaluestbl(m).OriginalReturnValue     := tLoadOverRideData(j).OriginalReturnValue;
                                l_utdtxn04.v_overridereturnvaluestbl(m).OverridenReturnValue    := tLoadOverRideData(j).OverridenReturnValue;
                                l_utdtxn04.v_overridereturnvaluestbl(m).ChangeType              := tLoadOverRideData(j).ChangeType;
                                l_utdtxn04.v_overridereturnvaluestbl(m).ChangeValue             := tLoadOverRideData(j).ChangeValue;
                                l_utdtxn04.v_overridereturnvaluestbl(m).GroupID                 := tLoadOverRideData(j).GroupID;
                            END IF;
                        END LOOP;
                    END IF;
                END LOOP;
                l_utdtxn04.v_overridereturnvaluestbl.DELETE;
                l_utdtxn04.v_overridereturnvaluestbl := tLoadOverRideData;
                IF pkTOBApplicable <> 0 THEN
                    IF NOT
                        pkgTxnBll_Custom.sfValidateTOBLoadDetails(ipFundID, ipTransactionDate, l_utdtxn04.v_overridereturnvaluestbl, '02', 'PS', pkgError) THEN
                        dbg('Call failed in Pkgtransactionbll.SfValidateTOBLoadDetails' || pkgError.ErrorCode);
                        RETURN;
                    END IF;
                END IF;
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                ROLLBACK;
                dbg('ERROR');
                dbg('Error is occured during spSetLoadOverRideData');
                dbg('Error Message is :' || SQLERRM);

                opErrorCode   := 'E-SQLERR';
                opErrorTable  := NULL;
                opErrorMsg    := SUBSTR(SQLERRM, 1, 255);
                opErrorNumber := 20054;
                spInsertResultTbl(opErrorCode, opErrorTable, opErrorMsg, 'spFillLoadOverrideDetails', ipKeyString, opErrorNumber, NULL);
        END spFillLoadOverrideDetails;

        PROCEDURE spSetDeriveLoadOverrideData(ipDerivedLoadId DerivedOverrideRetValTempTbl.DerivedLoadID%TYPE,
                                              ipFundID        DerivedOverrideRetValTempTbl.FundID%TYPE,
                                              ipParentLoadId  DerivedOverrideRetValTempTbl.ParentLoadID%TYPE,
                                              ipChangeType    DerivedOverrideRetValTempTbl.ChangeType%TYPE,
                                              ipChangeValue   DerivedOverrideRetValTempTbl.ChangeValue%TYPE
                                             ) IS
            tCount NUMBER := 0;
        BEGIN
            tCount := l_utdtxn04.v_derivedoverrideretvaltbl.COUNT + 1;
            IF ipChangeType IS NOT NULL AND ipChangeValue IS NULL THEN
                opErrorCode   := 'E-NULLDLOADOVER';
                opErrorMsg    := 'Change Value Can Not be NULL';
                opErrorNumber := 90038;
                pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); 
                RETURN;
            END IF;
            IF ipChangeType IS NULL AND ipChangeValue IS NOT NULL THEN
                opErrorCode   := 'E-INVCHANGETYPE';
                opErrorMsg    := 'Invalid change type';
                opErrorNumber := 90034;
                pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); 
                RETURN;
            END IF;
            l_utdtxn04.v_derivedoverrideretvaltbl(tCount).DerivedLoadId := ipDerivedLoadId;
            l_utdtxn04.v_derivedoverrideretvaltbl(tCount).FundID := ipFundID;
            l_utdtxn04.v_derivedoverrideretvaltbl(tCount).ParentLoadId := ipParentLoadId;
            IF ((ipChangeType IS NOT NULL AND ipChangeValue IS NULL) OR (ipChangeType IS NULL AND ipChangeValue IS NOT NULL)) THEN
                l_utdtxn04.v_derivedoverrideretvaltbl(tCount).ChangeType := NULL;
                l_utdtxn04.v_derivedoverrideretvaltbl(tCount).ChangeValue := NULL;
            ELSE
                l_utdtxn04.v_derivedoverrideretvaltbl(tCount).ChangeType := ipChangeType;
                l_utdtxn04.v_derivedoverrideretvaltbl(tCount).ChangeValue := ipChangeValue;
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                opErrorCode   := 'E-SQLERR';
                opErrorMsg    := SUBSTR(SQLERRM, 1, 255);
                opErrorNumber := 20225;
        END spSetDeriveLoadOverrideData;

        PROCEDURE spFillDerivedLODetails(ipUnitholderID     IN ConsolidatedTxnTbl.UnitHolderID%TYPE,
                                        ipFundID            IN ConsolidatedTxnTbl.FundID%TYPE,
                                        ipCIFNumber         IN ConsolidatedTxnTbl.CIFNumber%TYPE,
                                        ipTransactionDate   IN ConsolidatedTxnTbl.TransactionDate%TYPE
                                        ) IS

        FillDerivedLoadOverrideErr  EXCEPTION;
        tUHDeal                     pkgTransactionDal.UnitholderDealTblTyp;
        tDerivedLoadDetails         pkgTransactionDal.DerivedLoadDetailsTblTyp;
        blnUHDealMaintained         BOOLEAN := FALSE;
        tDerivedLoadOverRideData    pkgTransactionBll.ty_tb_derivedoverrideretvaltbl;
        j                           NUMBER := 0;
        tChangeValue                NUMBER := 0;
        Tempidx                     NUMBER := 0;
        BaseReturnValue             NUMBER := 0;

        BEGIN
            IF l_utdtxn04.v_derivedoverrideretvaltbl.COUNT > 0 THEN
                dbg('l_utdtxn04.v_derivedoverrideretvaltbl.COUNT' || l_utdtxn04.v_derivedoverrideretvaltbl.COUNT);
                FOR i IN l_utdtxn04.v_derivedoverrideretvaltbl.FIRST .. l_utdtxn04.v_derivedoverrideretvaltbl.LAST
                LOOP
                    pkgTransactionDal.spGetUnitholderDealForTxns(ipUnitholderID,
                                                                ipCIFNumber,
                                                                ipFundID,
                                                                NULL,
                                                                l_utdtxn04.v_derivedoverrideretvaltbl(i).ParentLoadID,
                                                                ipTransactionDate,
                                                                l_utdtxn04.v_derivedoverrideretvaltbl(i).DerivedLoadID,
                                                                'D',
                                                                tUHDeal,
                                                                pkgError);                                   
                    IF pkgError.ErrorCode <> 'I-SUCCESS' AND pkgError.ErrorCode <> 'E-NODATA' THEN
                        RAISE FillDerivedLoadOverrideErr;
                    END IF;
                    IF tUHDeal.COUNT > 0 THEN
                        blnUHDealMaintained := TRUE;
                    ELSE
                        blnUHDealMaintained := FALSE;
                    END IF;
                    pkgTransactionDal.spGetDerivedLoadDetailsInfo(l_utdtxn04.v_derivedoverrideretvaltbl(i).DerivedLoadID,
                                                                  tDerivedLoadDetails,
                                                                  pkgError,
                                                                  l_utdtxn04.v_derivedoverrideretvaltbl(i).ParentLoadID);
                                                                  
                    IF pkgError.ErrorCode <> 'I-SUCCESS' AND pkgError.ErrorCode <> 'E-NODATA' THEN
                        RAISE FillDerivedLoadOverrideErr;
                    END IF;
                    IF tDerivedLoadDetails.COUNT > 0 THEN 
                        FOR k IN tDerivedLoadDetails.FIRST .. tDerivedLoadDetails.LAST
                        LOOP
                            dbg('j =' || j);
                            dbg('i =' || i);
                            j := tDerivedLoadOverRideData.COUNT + 1;
                            tDerivedLoadOverRideData(j).FundID := l_utdtxn04.v_derivedoverrideretvaltbl(i).FundID;
                            tDerivedLoadOverRideData(j).UnitHolderID := ipUnitholderID;
                            tDerivedLoadOverRideData(j).DerivedLoadID := l_utdtxn04.v_derivedoverrideretvaltbl(i).DerivedLoadID;
                            tDerivedLoadOverRideData(j).ParentLoadID := tDerivedLoadDetails(k).ParentLoadID;
                            tDerivedLoadOverRideData(j).TransactionDate := ipTransactionDate;
                            IF blnUHDealMaintained THEN
                                Tempidx := 0;
                                IF tUHDeal.COUNT > 0 THEN
                                    FOR l IN tUHDeal.FIRST .. tUHDeal.LAST
                                    LOOP
                                        IF tUHDeal(l).LoadID = l_utdtxn04.v_derivedoverrideretvaltbl(i).DerivedLoadID THEN
                                            Tempidx := l;
                                        END IF;
                                    END LOOP;
                                END IF;
                                IF Tempidx <> 0 THEN
                                    BaseReturnValue := tUHDeal(Tempidx).ReturnValue;
                                ELSE
                                    BaseReturnValue := tDerivedLoadDetails(k).LoadPercentage;
                                END IF;
                            ELSE
                                BaseReturnValue := tDerivedLoadDetails(k).LoadPercentage;
                            END IF;
                            tDerivedLoadOverRideData(j).OriginalReturnValue := BaseReturnValue;
                            tChangeValue := 0;
                            IF l_utdtxn04.v_derivedoverrideretvaltbl(i).ChangeType IS NULL THEN
                            tChangeValue := BaseReturnValue;
                            ELSIF l_utdtxn04.v_derivedoverrideretvaltbl(i).ChangeType = 'I' THEN
                            tChangeValue := BaseReturnValue + l_utdtxn04.v_derivedoverrideretvaltbl(i).ChangeValue;
                            ELSIF l_utdtxn04.v_derivedoverrideretvaltbl(i).ChangeType = 'D' THEN
                            tChangeValue := BaseReturnValue - l_utdtxn04.v_derivedoverrideretvaltbl(i).ChangeValue;
                            ELSIF l_utdtxn04.v_derivedoverrideretvaltbl(i).ChangeType = 'R' THEN
                            tChangeValue := l_utdtxn04.v_derivedoverrideretvaltbl(i).ChangeValue;
                            END IF;
                            tDerivedLoadOverRideData(j).OverRidenReturnValue := tChangeValue;
                            tDerivedLoadOverRideData(j).ChangeType := l_utdtxn04.v_derivedoverrideretvaltbl(i).ChangeType;
                            tDerivedLoadOverRideData(j).ChangeValue := l_utdtxn04.v_derivedoverrideretvaltbl(i).ChangeValue;
                        END LOOP;
                    END IF;
                END LOOP;
                l_utdtxn04.v_derivedoverrideretvaltbl.DELETE;
                l_utdtxn04.v_derivedoverrideretvaltbl := tDerivedLoadOverRideData;
            END IF;
            opErrorCode   := 'I-SUCCESS';
            opErrorMsg    := 'ACTIVITY COMPLETED';
            opErrorNumber := 20056;
        EXCEPTION
            WHEN FillDerivedLoadOverrideErr THEN
                opErrorCode   := pkgError.ErrorCode;
                opErrorMsg    := pkgError.Description;
                opErrorNumber := pkgError.ErrorNumber;
            WHEN OTHERS THEN
                opErrorCode   := 'E-SQLERR';
                opErrorMsg    := SUBSTR(SQLERRM, 1, 255);
                opErrorNumber := 20058;
      END spFillDerivedLODetails;
  

BEGIN

    dbg('---------------Inside spFmgGenPseudoSwitch_h_Custom----------------------');
    dbg('ipKeyString ' || ipKeyString);
    dbg('IpModuleID ' || IpModuleID);
    dbg('ipAppDate ' || to_char(ipAppDate, 'dd-mon-yyyy'));
    dbg('ipFundID ' || ipFundID);
	
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: 12-Jul-2019 Starts
	pkgbulkauthorize_h_custom.pkg_SecTxnFlag := TRUE;
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: 12-Jul-2019 Ends
	
    SELECT NVL(COMMITCOUNTER,5)
        INTO PKGCOMMITCOUNTER
    FROM DefaultsTbl 
	WHERE FPKEY = IpModuleID;
	/* 
    opErrorCode   := 'E-SQLERR';
    opErrorTable  := 'CONSOLIDATEDTXNTBL';
    opErrorMsg    := 'Critical Databse Error';
    opErrorNumber := 20058;
	*/
    spCmnCheckClientCtry('PSEUDOCMNPRICE', tPseudoCmnPriceDt, ipModuleId);
    spCmnCheckClientCtry('PRICECURRENCY', tPriceCurrencyParam, ipModuleId);
    spCmnCheckClientCtry('TOBAPPLICABLE', pkTOBApplicable, ipModuleId);


    IF NVL(ipAppdate, TO_DATE('11-DEC-1800', 'DD-MON-YYYY')) = TO_DATE('11-DEC-1800', 'DD-MON-YYYY') THEN
        dbg('Application date can not be null');
        opErrorCode   := 'I-FAIL';
        opErrorNumber := 'Application date can not be null';
        RAISE RetNext;
    END IF;

    dbg('ipTransactionNumber ' || ipTxnNum);
    dbg('ipGOOrNot '           || ipGOOrNot);
    
    tRestrictedAMCs := sfGetParamText('PSGENRESTRICTEDAMCS', 'PSGENRESTRICTEDAMCS');
    spCmnCheckClientCtry('AFSSPECIFIC', tAFSspecific, ipModuleID);
    dbg('tRestrictedAMCs' || tRestrictedAMCs);

    FOR EachRec IN c_PseudoSwitch
    LOOP
        /* Savepoint to rollback in case of exception   */
        BEGIN
            dbg('I am executing for the txn......' || EachRec.TransactionNumber);
            SAVEPOINT NoUpdate;
            l_utdtxn04          := NULL;
            l_utdtxn04_Custom   := NULL;
            tMMFFund            := 0;
            tRedConfCount       := 0;

            FOR recMMFFund IN cur_MMFFund(EachRec.FundID)
            LOOP
                tMMFFund := recMMFFund.MMFFund;
            END LOOP;

            /*    IF tMMFFund <> 0 THEN

            IF EachRec.TransactionMode = 'P' AND EachRec.PercentApplied = 100 THEN
            SELECT   COUNT (1)
            INTO   tRedConfCount
            FROM   RedemptionConfirmTbl_Custom a
            WHERE   a.TransactionNumber = EachRec.TransactionNumber;
            IF tRedConfCount = 0 THEN
            dbg('MMF fund...redemption not confirmed');
            opErrorCode   := 'E-TXNNOTCONFIRMED';
            opErrorNumber := 20384;
            opErrorMsg    := 'Transaction is not confirmed';
            pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); 
            RAISE BODExcep;
            END IF;
            END IF;
            END IF;*/
            
            tTransactionDate := EachRec.TransactionDate;
            SELECT DefaultSourceID, DistributorInstallation
                INTO l_utdtxn04.v_consolidatedtxntbl.SourceID, tDistributorInstallation
            FROM DefaultsTbl
                WHERE FPKey = ipModuleID;
            dbg('tDistributorInstallation b4 IF :' || tDistributorInstallation);
            
            IF tDistributorInstallation = 0 THEN
                tDistributorInstallation := 0;
                spCmnCheckClientCtry('AFSSPECIFIC', tAFSspecific, ipModuleID);
                IF tAFSspecific = 0 THEN
                    SELECT COUNT(*)
                        INTO tDistributorInstallation
                    FROM ModuleProfileSyn
                        WHERE AgentCode = (SELECT EntityID FROM TxnIntermediaryTbl
                    WHERE TransactionNumber = EachRec.TransactionNumber
                        AND EntityType = 'A'
                        AND FromOrToLeg = 'F')
                        AND InstallType = 'D';

                ELSE
                    SELECT COUNT(*)
                        INTO tDistributorInstallation
                    FROM AFSServicedAgents
                    WHERE EntityID = (SELECT EntityID FROM TxnIntermediaryTbl
                    WHERE TransactionNumber = EachRec.TransactionNumber
                        AND EntityType = 'A'
                        AND FromOrToLeg = 'F');
                END IF; 
                dbg('tDistributorInstallation  :' || tDistributorInstallation);
            ELSE
                tDistributorInstallation := 0;
            END IF;

            IF tDistributorInstallation = 0 THEN
                --Nagaraju B :: FCIS_12.4.0.0.0$HSBCHK_R5 B :: Parking Money Handling Logic ::15_nov-2017 :: start
                --l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber         := EachRec.TransactionNumber;
                -- TAO :: GDTA-13782 :: 31-MAR-2025 :: STARTS
		--l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber         := EachRec.ReferenceNumber;
            	pkgbulkauthorize_h_custom.pkg_RefNumber 		:= EachRec.ReferenceNumber;
		dbg('pkgbulkauthorize_h_custom.pkg_RefNumber: '||pkgbulkauthorize_h_custom.pkg_RefNumber);        
                -- TAO :: GDTA-13782 :: 31-MAR-2025 :: ENDS
		--Nagaraju B :: FCIS_12.4.0.0.0$HSBCHK_R5 B :: Parking Money Handling Logic ::15_nov-2017 ::  End
                l_utdtxn04.v_consolidatedtxntbl.TransactionNumber       := NULL;  
                l_utdtxn04.v_consolidatedtxntbl.AgentCode               := EachRec.AgentCode;
                l_utdtxn04.v_consolidatedtxntbl.BranchCode              := EachRec.BranchCode;
                --l_utdtxn04.v_consolidatedtxntbl.FundID                := EachRec.SubscriptionFundID;
                l_utdtxn04.v_consolidatedtxntbl.SubscriptionFundID      := EachRec.SubscriptionFundID; -- Ahamed
                l_utdtxn04.v_consolidatedtxntbl.FundID                  := EachRec.FundID;
                l_utdtxn04.v_consolidatedtxntbl.UnitHolderID            := EachRec.UnitHolderID;
                l_utdtxn04.v_consolidatedtxntbl.AcknowledgementPrinted  := -1;
                l_utdtxn04.v_consolidatedtxntbl.ConfirmationPrinted     := -1;
                l_utdtxn04.v_consolidatedtxntbl.Mod_No                  := 1;
                --Nagaraju B :: FCIS_12.4.0.0.0$HSBCHK_R5 B :: Parking Money Handling Logic ::15_nov-2017 ::  satrt
                --l_utdtxn04.v_consolidatedtxntbl.Remarks                 := NULL;
                l_utdtxn04.v_consolidatedtxntbl.Remarks                 := EachRec.TransactionNumber;
                --Nagaraju B :: FCIS_12.4.0.0.0$HSBCHK_R5 B :: Parking Money Handling Logic ::15_nov-2017 ::  end
                l_utdtxn04.v_consolidatedtxntbl.RefType                 := EachRec.RefType;
                l_utdtxn04.v_consolidatedtxntbl.Maker_ID                := 'SYSTEM';
                l_utdtxn04.v_consolidatedtxntbl.Maker_Dt_Stamp          := ipAppDate;
                --l_utdtxn04.v_consolidatedtxntbl.Checker_ID            := 'SYSTEMAU';
                --l_utdtxn04.v_consolidatedtxntbl.Checker_Dt_Stamp      := ipAppDate;
                l_utdtxn04.v_consolidatedtxntbl.Auth_Stat               := 'U'; 
                l_utdtxn04.v_consolidatedtxntbl.SentToRegistrar         := 0;
                l_utdtxn04.v_consolidatedtxntbl.AcknowledgementPrinted  := 0; 
                l_utdtxn04.v_consolidatedtxntbl.ConfirmationPrinted     := 0;
                l_utdtxn04.v_consolidatedtxntbl.Mod_No                  := 1;
                l_utdtxn04.v_consolidatedtxntbl.SentToRegistrar         := 0;
                l_utdtxn04.v_consolidatedtxntbl.TransactionMode         := 'U'; -- ahamed
                l_utdtxn04.v_consolidatedtxntbl.ModuleID                := ipModuleID;
                --l_utdtxn04.v_consolidatedtxntbl.UHIDOrRefNo           := 'U'; -- Ahamed Original Txn not updating any value so commented.
                dbg('---------------1---------------');
                l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden   := NULL;
                l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate    := 'N';
                l_utdtxn04.v_consolidatedtxntbl.BrokerCode              := NULL;
                l_utdtxn04.v_consolidatedtxntbl.ParentBrokerCode        := NULL;
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
				--l_utdtxn04.v_consolidatedtxntbl.ToFundID                := NULL; 
				l_utdtxn04.v_consolidatedtxntbl.ToFundID                := EachRec.ToFundID;
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
                l_utdtxn04.v_consolidatedtxntbl.ToUnitholderID          := NULL;
                l_utdtxn04.v_consolidatedtxntbl.PercentApplied          := NULL;
                l_utdtxn04.v_consolidatedtxntbl.DateAlloted             := NULL;
                l_utdtxn04.v_consolidatedtxntbl.UnitsAlloted            := NULL;
				-- TAO :: Khushi :: GDTA-13782 :: 31-MAR-2025 :: STARTS
                --l_utdtxn04.v_consolidatedtxntbl.UnitsApplied            := EachRec.UnitsApplied; -- Ahamed
				l_utdtxn04.v_consolidatedtxntbl.UnitsApplied            := pkgTransactionBll.pkgTxn.V_CONSOLIDATEDTXNTBL.UNITSAPPLIED - EachRec.UnitsApplied;
				-- TAO :: Khushi :: GDTA-13782 :: 31-MAR-2025 :: ENDS
                l_utdtxn04.v_consolidatedtxntbl.UnitsConfirmed          := NULL;
                l_utdtxn04.v_consolidatedtxntbl.UnitsRejected           := NULL;
                l_utdtxn04.v_consolidatedtxntbl.AmountRejected          := NULL;
                l_utdtxn04.v_consolidatedtxntbl.GrossOrNet              := 'G';
                l_utdtxn04.v_consolidatedtxntbl.GrossAmtInFBCcy         := NULL;
                l_utdtxn04.v_consolidatedtxntbl.NetAmtInFBCcy           := NULL;
                l_utdtxn04.v_consolidatedtxntbl.SettlementAmtInTxnCcy   := NULL;
                l_utdtxn04.v_consolidatedtxntbl.Issued                  := 0;
                l_utdtxn04.v_consolidatedtxntbl.CertReqd                := 0;
                l_utdtxn04.v_consolidatedtxntbl.SingleCert              := 0;
                l_utdtxn04.v_consolidatedtxntbl.ToSingleCert            := NULL;
                l_utdtxn04.v_consolidatedtxntbl.CommunicationMode       := EachRec.CommunicationMode;
                l_utdtxn04.v_consolidatedtxntbl.PolicyNumber            := EachRec.PolicyNumber;
                l_utdtxn04.v_consolidatedtxntbl.ProductID               := EachRec.ProductID;
                l_utdtxn04.v_consolidatedtxntbl.CIFNumber               := EachRec.CIFNumber;
                l_utdtxn04.v_consolidatedtxntbl.tocifnumber             := NULL;
                l_utdtxn04.v_consolidatedtxntbl.provisionalflag         := NULL;
                l_utdtxn04.v_consolidatedtxntbl.LOIApplicable           := 0;
                l_utdtxn04.v_consolidatedtxntbl.Enricher                := NULL;
                l_utdtxn04.v_consolidatedtxntbl.EnrichDate              := NULL;
                l_utdtxn04.v_consolidatedtxntbl.EnrichChecker           := NULL;
                l_utdtxn04.v_consolidatedtxntbl.EnrichCheckerDate       := NULL;
                l_utdtxn04.v_consolidatedtxntbl.SettlementAmtInFBCcy    := NULL;
				--SHAZIA :: TAO :: BSTA-7533 :: Only one switch out transaction would be created if there is not sufficient unit balance  :: 03-April-2024 :: START
				l_utdtxn04.v_consolidatedtxntbl.orderreceiveddate       := EachRec.orderreceiveddate;
				l_utdtxn04.v_consolidatedtxntbl.orderreceivedtime       := EachRec.orderreceivedtime;
				l_utdtxn04.v_consolidatedtxntbl.orderrecdtimezone       := EachRec.orderrecdtimezone;
				--SHAZIA :: TAO :: BSTA-7533 :: Only one switch out transaction would be created if there is not sufficient unit balance  :: 03-April-2024 :: END
                IF tPriceCurrencyParam <> 0 THEN
					l_utdtxn04.v_consolidatedtxntbl.SettlementAmtInPRCcy:= NULL;
                END IF;
                l_utdtxn04.v_consolidatedtxntbl.WithdrawMoneyPayable    := NULL;
                l_utdtxn04.v_consolidatedtxntbl.IraLiquidationInd       := NULL;
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
				--l_utdtxn04.v_consolidatedtxntbl.TransactionSubType    := 'S';
				IF (EachRec.TransactionType <> '04') THEN 
					l_utdtxn04.v_consolidatedtxntbl.TransactionSubType  := 'S';  
				ELSE
					l_utdtxn04.v_consolidatedtxntbl.TransactionSubType  := 0;
				END IF;
				--fundmerger has the value 'U'
				IF(EachRec.Transactiontype = '04' AND l_utdtxn04.v_consolidatedtxntbl.RefType = 'FM')THEN
							l_utdtxn04.v_consolidatedtxntbl.UHIDOrRefNo           :=  'U';
				END IF;
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
                /*       BEGIN
                SELECT 1
                INTO l_utdtxn04.v_consolidatedtxntbl.TransactionSubType
                FROM UnitholderFundTbl
                WHERE UnitHolderID = EachRec.UnitHolderID
                AND FundID = EachRec.SubscriptionFundID Ahamed
                AND FundID = EachRec.FundID
                AND UnitBalance + BlockedUnits + ProvisionalUnits > 0;
                EXCEPTION
                WHEN OTHERS THEN
                l_utdtxn04.v_consolidatedtxntbl.TransactionSubType := 'S'; -- Ahamed
                END;*/

                l_utdtxn04.v_consolidatedtxntbl.ProductTransaction          := 'U';
                l_utdtxn04.v_consolidatedtxntbl.CheckNumber                 := NULL;
                l_utdtxn04.v_consolidatedtxntbl.EntityType                  := NULL;
                l_utdtxn04.v_consolidatedtxntbl.EntityID                    := NULL;
                l_utdtxn04.v_consolidatedtxntbl.DealNumber                  := NULL;
                l_utdtxn04.v_consolidatedtxntbl.OldDealNumber               := NULL;
                l_utdtxn04.v_consolidatedtxntbl.DeliveryOption              := 'R';
                l_utdtxn04.v_consolidatedtxntbl.UnitTrackingIndicator       := 1;
                l_utdtxn04.v_consolidatedtxntbl.ExchangeRateStatus          := 'C';
                l_utdtxn04.v_consolidatedtxntbl.ExchRateEnricher            := NULL;
                l_utdtxn04.v_consolidatedtxntbl.ExchRateEnrichDate          := NULL;
                l_utdtxn04.v_consolidatedtxntbl.ExchRateEnrichChecker       := NULL;
                l_utdtxn04.v_consolidatedtxntbl.ExchRateEnrichCheckerDate   := NULL;
                l_utdtxn04_Custom.v_constxncustom.InternalRefCode           := EachRec.InternalRefCode;
                l_utdtxn04_Custom.v_constxncustom.CampaignCode              := EachRec.CampaignCode;
                l_utdtxn04_Custom.v_constxncustom.NotionalTxn               := NULL;
                l_utdtxn04_Custom.v_constxncustom.TOBID                     := EachRec.TOBID;
                l_utdtxn04_Custom.v_constxncustom.SubscriptionTOBID         := EachRec.SubscriptionTOBID;
                tFromFundBaseCcy                                            := NULL;
				--FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  :: 6/JUL/2020 STARTS
				l_utdtxn04_Custom.v_constxncustom.SWITCHOUTAGEPREF			:= EachRec.switchoutagepref;
				l_utdtxn04_Custom.v_constxncustom.CLASSIFY_INFLOW_MONEY		:= EachRec.classify_inflow_money;
				--FCIS_12.4.0.0.0$HSBCHK_R16 :: POOJA YADAV :: TRANSACTION  :: 6/JUL/2020 ENDS

                IF c_TxnCurrency%ISOPEN THEN
                    CLOSE c_TxnCurrency;
                END IF;

                FOR EachCurr IN c_TxnCurrency(EachRec.FundID)
                LOOP
                    tFromFundBaseCcy := EachCurr.FundBaseCurrency;
                END LOOP;

                IF c_TxnCurrency%ISOPEN THEN
                    CLOSE c_TxnCurrency;
                END IF;

                tToFundBaseCcy      := NULL;

                FOR EachCurr IN c_TxnCurrency(l_utdtxn04.v_consolidatedtxntbl.FundID)
                LOOP
                    tToFundBaseCcy  := EachCurr.FundBaseCurrency;
                END LOOP;
                dbg('---------------2---------------tFromFundBaseCcy ' || tFromFundBaseCcy);
                --THIS IS IF NO DATA FOUND IN UHBankDetailsTbl START
                BEGIN
                    tUHBankDetailsRec := sfGetUHBankDetailsTbl(EachRec.UnitHolderID,
                    tFromFundBaseCcy,
                    l_utdtxn04.v_consolidatedtxntbl.FundID,
                    EachRec.TransactionType);
                    pCount := 1;
                    dbg('---------------2---------------pCount ' || pCount);
                EXCEPTION
                    WHEN NO_DATA_FOUND THEN
                        pCount := 0;
                    WHEN OTHERS THEN
                        opErrorCode   := 'E-SQLERR';
                        opErrorTable  := NULL;
                        opErrorMsg    := SUBSTR(SQLERRM, 1, 255);
                        opErrorNumber := 20054;
                        RAISE BODExcep;
                END;

                IF tAFSspecific <> 0 THEN
                    IF sfIsCPFUnitholder(l_utdtxn04.v_consolidatedtxntbl.UnitHolderID, ipModuleID, tUHAccountType) THEN
                        IF pCount = 0 THEN
                            opErrorCode   := 'E-UHBANKDETAILS';
                            opErrorMsg    := 'Default UH Bank Account does not exists for the Transaction Currency';
                            opErrorTable  := 'UHBANKDETAILSTBL';
                            opErrorNumber := 20054;
                            pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); 
                            RAISE BODExcep;
                        END IF;
                    ELSE
                        pCount := 0;
                    END IF;
                END IF;

                dbg('---------------3---------------pCount ' || pCount);
                IF pCount > 0 THEN
                    l_utdtxn04.v_consolidatedtxntbl.PaymentMode     := 'T';
                    l_utdtxn04.v_consolidatedtxntbl.ClearingDate    := NULL;
                    tDraweeBankCode                                 := tUHBankDetailsRec.BankCode;
                    tTransferBranchCode                             := tUHBankDetailsRec.BranchCode;
                    tTransferAccountType                            := tUHBankDetailsRec.AccountType;
                    tTransferAccountNumber                          := tUHBankDetailsRec.AccountNumber;
                    tTransferAccountCurrency                        := tUHBankDetailsRec.AccountCurrency;
                    l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode  := 'T';
                    tTransferAccountHolderName                      := tUHBankDetailsRec.AccountName;
                    l_utdtxn04.v_consolidatedtxntbl.PaymentStatus   := 'A';
                    l_utdtxn04.v_consolidatedtxntbl.PaymentAllowed  := '1';
                    tPaymentType                                    := 'S';
					--MEGHA :: TAO :: Parking money :: 19-09-2024 :: START
					/*
					Commenting this as bankdetails has no role in 04 and adding at end
			        --MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
					IF(EachRec.Transactiontype = '04')THEN
						l_utdtxn04.v_consolidatedtxntbl.PaymentMode     := NULL;
					END IF;	
					-- for 04 fundmerger 
					IF(EachRec.Transactiontype = '04' AND l_utdtxn04.v_consolidatedtxntbl.RefType='FM' )THEN
						l_utdtxn04.v_consolidatedtxntbl.PaymentMode     := NULL;
						l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode  := NULL;
						l_utdtxn04.v_consolidatedtxntbl.PaymentAllowed  := NULL;
						tDraweeBankCode                                 := NULL;
						tTransferBranchCode                             := NULL;
						tPaymentType                                    := NULL;
						tTransferAccountCurrency						:= NULL;
						tTransferAccountHolderName                      := NULL;
						tTransferAccountNumber                          := NULL;
						tTransferAccountType                            := NULL;
				    END IF;
				    --MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
					*/
					--MEGHA :: TAO :: Parking money :: 19-09-2024 :: END
                ELSE
                    IF tAFSspecific = 0 THEN
                        l_utdtxn04.v_consolidatedtxntbl.PaymentMode     := 'C';
                        l_utdtxn04.v_consolidatedtxntbl.ClearingDate    := NULL;
                        l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode  := 'C';
                        l_utdtxn04.v_consolidatedtxntbl.PaymentStatus   := 'A';
                        l_utdtxn04.v_consolidatedtxntbl.PAYMENTALLOWED  := '1';
                        tDraweeBankCode                                 := NULL;
                        tTransferBranchCode                             := NULL;
                        tTransferAccountType                            := NULL;
                        tTransferAccountNumber                          := NULL;
                        tTransferAccountCurrency                        := NULL;
                        tPaymentType                                    := 'S';
                    ELSE
                        l_utdtxn04.v_consolidatedtxntbl.PaymentMode     := 'T';
                        l_utdtxn04.v_consolidatedtxntbl.ClearingDate    := NULL;
                        l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode  := 'T';
                        l_utdtxn04.v_consolidatedtxntbl.PaymentStatus   := 'A';
                        l_utdtxn04.v_consolidatedtxntbl.PAYMENTALLOWED  := '1';
                        tDraweeBankCode                                 := 'BKSGNABANK';
                        tTransferBranchCode                             := 'BBSGNABANK';
                        tTransferAccountType                            := 'S';
                        tTransferAccountNumber                          := '9999999999';
                        tTransferAccountCurrency                        := tFromFundBaseCcy;
                        tPaymentType                                    := 'T';
                        tTransferAccountHolderName                      := 'Not Available'; 
                    END IF;
                dbg('Unitholder does not have any Bank Details for the Fund Base Currency');
                dbg('EachRec.SubscriptionFundID ' || EachRec.SubscriptionFundID);
                dbg('EachRec.TransactionNumber ' || EachRec.TransactionNumber);
                dbg('EachRec.FundID ' || EachRec.FundID);
                dbg('EachRec.UnitHolderID ' || EachRec.UnitHolderID);
                    IF tAFSspecific = 0 THEN
                        FOR eachTpr IN cur_TxnProcessingRules(EachRec.FundID)
                            LOOP
                            dbg('eachTpr.LinkToUnSettledInflows' || eachTpr.LinkToUnSettledInflows);
                            tLinkedUnSettledInflow := eachTpr.LinkToUnSettledInflows;
                        END LOOP;
                        IF tLinkedUnSettledInflow <> 0 THEN
                            dbg('Inside the If Part --> Link To UnSettled Inflow is Set to Yes ');
                            dbg('Linked to Unsettled Inflow FOR the Fund :' || EachRec.SubscriptionFundID || ' is ' || tLinkedUnSettledInflow);
                            /*Get the Settlement Status for the Transaction Number,FundID - UnitHolderID*/
                            FOR eachTxnSettled IN cur_TxnSettled(EachRec.TransactionNumber, EachRec.FundID, EachRec.UnitHolderID)
                            LOOP
                            dbg('eachTxnSettled.Settled' || eachTxnSettled.Settled);
                            tTxnSettled := eachTxnSettled.Settled;
                            END LOOP;
                            dbg('tTxnSettled' || tTxnSettled);
                            IF tTxnSettled = 'N' THEN
                                dbg('Inside the If Part --> i.e. Redemption Transaciton is Not Settled/Alloted');
                                l_utdtxn04.v_consolidatedtxntbl.PaymentMode    := 'T';
                                l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode := 'T';
                                l_utdtxn04.v_consolidatedtxntbl.PaymentStatus  := 'I';
                                l_utdtxn04.v_consolidatedtxntbl.PAYMENTALLOWED := '1';
                                tPaymentType := 'S';
                            END IF;
                        END IF;
                    END IF;
                END IF;
				
				--MEGHA :: TAO :: Parking money :: 19-09-2024 :: START
				IF(EachRec.Transactiontype = '04')THEN
					l_utdtxn04.v_consolidatedtxntbl.PaymentMode     := NULL; 
				END IF;	
				-- for 04 fundmerger 
				IF(EachRec.Transactiontype = '04' AND l_utdtxn04.v_consolidatedtxntbl.RefType='FM' )THEN
					l_utdtxn04.v_consolidatedtxntbl.PaymentMode     := NULL;
					l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode  := NULL;
					l_utdtxn04.v_consolidatedtxntbl.PaymentAllowed  := NULL;
					tDraweeBankCode                                 := NULL;
					tTransferBranchCode                             := NULL;
					tPaymentType                                    := NULL;
					tTransferAccountCurrency						:= NULL;
					tTransferAccountHolderName                      := NULL;
					tTransferAccountNumber                          := NULL;
					tTransferAccountType                            := NULL;
				END IF;
				--MEGHA :: TAO :: Parking money :: 19-09-2024 :: END
				
                IF tPriceCurrencyParam = 0 THEN
                    l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount := EachRec.SettlementAmtInFBCcy;
                ELSE
                    l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount := EachRec.SettlementAmtInPRCcy;
                END IF;
                l_utdtxn04.v_consolidatedtxntbl.TransactionCurrency := tFromFundBaseCcy;
                IF tPriceCurrencyParam <> 0 THEN
                    l_utdtxn04.v_consolidatedtxntbl.PriceCurrency := tFromFundBaseCcy;
                END IF;
                l_utdtxn04.v_consolidatedtxntbl.FromFundPriceBasis  := EachRec.subscriptionpricebasis;
                l_utdtxn04.v_consolidatedtxntbl.ToFundPriceBasis    := NULL; 
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START         
                --l_utdtxn04.v_consolidatedtxntbl.TransactionType   := '03';
				l_utdtxn04.v_consolidatedtxntbl.TransactionType     := EachRec.TransactionType; 
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
                l_utdtxn04.v_consolidatedtxntbl.BaseCost            := NULL;
                l_utdtxn04.v_consolidatedtxntbl.ToPolicyNumber      := NULL;
                l_utdtxn04.v_consolidatedtxntbl.TransactionDate     := tTransactionDate;
                --MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
				IF (l_utdtxn04.v_consolidatedtxntbl.TransactionType <> '04') THEN
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
					dbg('-----------Before opening c_Pseudosub----------------');
					dbg('-----------Before opening EachRec.SubscriptionFundID----------------' || EachRec.SubscriptionFundID);
					dbg('-----------Before opening EachRec.TransactionNumber ----------------' || EachRec.TransactionNumber);
					IF c_Pseudosub%ISOPEN THEN
						CLOSE c_Pseudosub;
					END IF;

					OPEN c_Pseudosub(EachRec.SubscriptionFundID, EachRec.TransactionNumber);
					FETCH c_Pseudosub
					INTO tPseudoSwitchDetailsTbl;

					IF c_Pseudosub%NOTFOUND THEN
						opErrorCode   := 'E-NOTFOUND';
						opErrorMsg    := 'Pseudo Switch Details Are Not Found FOR The Transction:' || EachRec.TransactionNumber;
						opErrorNumber := 20037;
						opErrorProc   := 'spFmgGenSwiOldNewMny_h_Custom';
						pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg);
						CLOSE c_Pseudosub;
						RAISE BODExcep;
					END IF;

                l_utdtxn04.v_consolidatedtxntbl.FromPriceDate := tPseudoSwitchDetailsTbl.SubscriptionPriceDate;
                --dbg('--------l_utdtxn04.v_consolidatedtxntbl.FromPriceDate-------------' || l_utdtxn04.v_consolidatedtxntbl.FromPriceDate);
                DBG('TEST********************************************************************************');
                DBG('TEST********************************************************************************' || l_utdtxn04.v_consolidatedtxntbl.FromPriceDate);
                DBG('TEST********************************************************************************' || l_utdtxn04.v_consolidatedtxntbl.TransactionDate);
                DBG('TEST********************************************************************************' || tPseudoCmnPriceDt);

                IF tPseudoCmnPriceDt <> 0 THEN
                DBG('TEST******************************************************************************** HERE 1');
                spFMGGetCalendarDetails(l_utdtxn04.v_consolidatedtxntbl.TransactionDate --l_utdtxn04.v_consolidatedtxntbl.FromPriceDate --ipappdate
                                        ,
                                        1 --ipnumberofdayspre
                                        ,
                                        1 --ipnumberofdaysnext
                                        ,
                                        ipmoduleid,
                                        tholiday,
                                        tpreviousworkdate,
                                        tnextworkdate,
                                        opErrorCode,
                                        opErrorMsg,
                                        l_utdtxn04.v_consolidatedtxntbl.FundID,
                                        'F');
                DBG('TEST******************************************************************************** opErrorCode ' || opErrorCode);            
                    IF opErrorCode <> 'I-SUCCESS' THEN
                        RAISE BODExcep;
                    END IF;

                    IF tholiday <> 0 THEN
                    opErrorCode   := 'E-PRCDATE';
                    opErrorMsg    := 'Common Price Date cannot be derived for the non-daily frequency funds with different price days/calendar basis';
                    opErrorNumber := '90142';
                    opErrorProc   := 'spFmgGenPseudoSwitch_h_Custom';
                    pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); 
                    END IF;
                END IF; 
                dbg('---------------4---------------');
                DBG('TEST******************************************************************************** HERE 2');    
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
				END IF; 
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
                /* call to check Holiday OR not */
                spFMGGetCalendarDetails(l_utdtxn04.v_consolidatedtxntbl.TransactionDate --ipappdate
                                        ,
                                        1 --ipnumberofdayspre
                                        ,
                                        1 --ipnumberofdaysnext
                                        ,
                                        ipmoduleid,
                                        tholiday,
                                        tpreviousworkdate,
                                        tnextworkdate,
                                        opErrorCode,
                                        opErrorMsg,
                                        l_utdtxn04.v_consolidatedtxntbl.FundID,
                                        'F');

                IF opErrorCode <> 'I-SUCCESS' THEN
                    RAISE BODExcep;
                END IF;

                IF tholiday <> 0 THEN
                    l_utdtxn04.v_consolidatedtxntbl.TransactionDate := tnextworkdate;
                END IF;

                dbg('Transaction Date is :' || l_utdtxn04.v_consolidatedtxntbl.TransactionDate);
                IF tCurrencyOfExpression IS NULL THEN
                    spCmnCheckClientCtry('CCYOFEXPRESSION', tCurrencyOfExpression, ipModuleId);
                END IF;

                IF tCurrencyOfExpression <> 0 THEN
                    BEGIN
                        SELECT COEEnabled
                            INTO tCOEEnabled
                        FROM FundDemoGraphicsTbl
                        WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                            AND RuleEffectiveDate = (SELECT MAX(RuleeffectiveDate)
                        FROM FundDemoGraphicsTbl
                        WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                            AND Ruleeffectivedate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate
							--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
                            --AND Auth_Stat = 'A'
							AND ONCE_AUTH ='Y' AND RECORD_STAT ='O')
                            --AND Auth_Stat = 'A';
							AND ONCE_AUTH ='Y' AND RECORD_STAT ='O';
							--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
                    EXCEPTION
						WHEN NO_DATA_FOUND THEN
							Dbg('Inside no data found...');
                            tCOEEnabled := 'N';
                        WHEN OTHERS THEN
                            tCOEEnabled := 'N';
                    END;

                    IF tPriceCurrencyParam = 0 THEN
                        IF tCOEEnabled = 'Y' THEN
                            BEGIN
                                SELECT 1 AS COEApplied
                                    INTO tCOEApplied
                                FROM FundPriceCurrencyHdrtbl
                                WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                                    AND RuleEffectiveDate = (SELECT MAX(RuleeffectiveDate)
                                FROM FundDemoGraphicsTbl
                                WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                                    AND Ruleeffectivedate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate
									--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
                                    --AND Auth_Stat = 'A')
									AND ONCE_AUTH ='Y' AND RECORD_STAT ='O')
									--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
                                    AND CurrencyCode = l_utdtxn04.v_consolidatedtxntbl.TransactionCurrency;
                            EXCEPTION
								WHEN NO_DATA_FOUND THEN
									Dbg('Inside no data found..');
                                    tCOEApplied := 0;
                                WHEN OTHERS THEN
                                    tCOEApplied := 0;
                            END;
                        END IF;

                    ELSE
                        IF tCOEEnabled = 'Y' THEN
                            BEGIN
                                SELECT 1 AS COEApplied
                                    INTO tCOEApplied
                                FROM FundPriceCurrencyHdrtbl
                                WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                                    AND RuleEffectiveDate = (SELECT MAX(RuleeffectiveDate)
                                FROM FundDemoGraphicsTbl
                                WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                                    AND Ruleeffectivedate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate
                                    AND Record_Stat = 'O'
                                    AND Once_Auth = 'Y')
                                    AND CurrencyCode = l_utdtxn04.v_consolidatedtxntbl.PriceCurrency;
                            EXCEPTION
								WHEN NO_DATA_FOUND THEN
									Dbg('Inside no data found..');
                                    tCOEApplied := 0;
                                WHEN OTHERS THEN
                                    tCOEApplied := 0;
                            END;
                        END IF;
                    END IF;
                ELSE
                    tCOEApplied := 0;
                END IF;

                IF tFromFundBaseCcy = tToFundBaseCcy OR tCOEApplied <> 0 THEN
                    dbg('---------------5---------------');
                    l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED := 1;
                    IF tPriceCurrencyParam = 0 THEN
                        l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := EachRec.SettlementAmtInFBCcy;
                    ELSE
                        l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := EachRec.SettlementAmtInPRCcy;
                    END IF;
                    l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT                := NULL;
                    l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO          := NULL;
                    l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden         := NULL;
                    l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO := NULL;
                END IF;
                dbg('---------------6---------------');
                IF l_utdtxn04.v_txnintermediarytbl.COUNT > 0 THEN
                    l_utdtxn04.v_txnintermediarytbl.DELETE;
                END IF;
                tAgentCode := NULL;
                FOR eachintermidary IN (SELECT * FROM TxnIntermediaryTbl WHERE TransactionNumber = EachRec.TransactionNumber)
                LOOP
                    pkCount := l_utdtxn04.v_txnintermediarytbl.COUNT + 1;
                    l_utdtxn04.v_txnintermediarytbl(pkCount).TransactionNumber      := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
                    l_utdtxn04.v_txnintermediarytbl(pkCount).ReferenceNumber        := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
                    l_utdtxn04.v_txnintermediarytbl(pkCount).EntityID               := eachintermidary.EntityID;
                    dbg('l_utdtxn04.v_txnintermediarytbl(pkCount).EntityID 222 ' || l_utdtxn04.v_txnintermediarytbl(pkCount).EntityID);
                    l_utdtxn04.v_txnintermediarytbl(pkCount).EntityType             := eachintermidary.EntityType;
                    l_utdtxn04.v_txnintermediarytbl(pkCount).SplitPercentage        := eachintermidary.SplitPercentage;
                    l_utdtxn04.v_txnintermediarytbl(pkCount).FromOrToLeg            := eachintermidary.FromOrToLeg;
                    IF eachintermidary.EntityType = 'A' AND eachintermidary.FromOrToLeg = 'F' THEN
                        tAgentCode := eachintermidary.EntityID;
                    END IF;
                END LOOP;
                dbg('---------------7---------------');
                /* Fill InterMediary Records */
                IF l_utdtxn04.v_txnintermediarytbl.COUNT > 0 THEN
                    l_utdtxn04.v_txnintermediarytbl.DELETE;
                END IF;
                dbg('---------------8---------------');
                
                FOR eachintermidary IN (SELECT * FROM TxnIntermediaryTbl WHERE TransactionNumber = EachRec.TransactionNumber)
                LOOP
                    pkCount := l_utdtxn04.v_txnintermediarytbl.COUNT + 1;
                    l_utdtxn04.v_txnintermediarytbl(pkCount).TransactionNumber      := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
                    l_utdtxn04.v_txnintermediarytbl(pkCount).ReferenceNumber        := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
                    l_utdtxn04.v_txnintermediarytbl(pkCount).EntityID               := eachintermidary.EntityID;
                    dbg('l_utdtxn04.v_txnintermediarytbl(pkCount).EntityID 111 ' || l_utdtxn04.v_txnintermediarytbl(pkCount).EntityID);
                    l_utdtxn04.v_txnintermediarytbl(pkCount).EntityType             := eachintermidary.EntityType;
                    l_utdtxn04.v_txnintermediarytbl(pkCount).SplitPercentage        := eachintermidary.SplitPercentage;
                    l_utdtxn04.v_txnintermediarytbl(pkCount).FromOrToLeg            := eachintermidary.FromOrToLeg;
                END LOOP;
                
                /* Fill The Clearing Tbl Records */
                tClearingTblRec.TransactionNumber   := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
                tClearingTblRec.ReferenceNumber     := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
                tClearingTblRec.TransactionDate     := ipAppDate;
                tClearingTblRec.ClearingDate        := l_utdtxn04.v_consolidatedtxntbl.ClearingDate;
                tClearingTblRec.CLEARINGSTATUS      := NULL;
                tClearingTblRec.Mod_No              := 1;
                tClearingTblRec.Maker_ID            := 'SYSTEM';
                tClearingTblRec.Maker_Dt_Stamp      := ipAppDate;
                tClearingTblRec.AgentCode           := EachRec.AgentCode;
                tClearingTblRec.BranchCode          := EachRec.BranchCode;
                dbg('---------------10---------------');
                SELECT NoOfDecimals, RoundOffTruncate 
				INTO tToCcyNoOfDec, tToCcyRoundTrunc 
				FROM CurrencyTbl 
				WHERE CurrencyCode = tToFundBaseCcy;
                dbg('---------------11---------------');
                l_utdtxn04.v_overridereturnvaluestbl.DELETE;
                l_utdtxn04.v_derivedoverrideretvaltbl.DELETE;
                dbg(' EachRec.FundID, EachRec.TransactionNumber ' || EachRec.FundID || EachRec.TransactionNumber);
                dbg('---------------A1---------------');
                dbg(' EachRec.FundID, EachRec.Transactiontype ' || EachRec.Transactiontype);
                dbg(' EachRec.FundID, EachRec.        reftype ' || EachRec.reftype);
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
				IF (l_utdtxn04.v_consolidatedtxntbl.TransactionType <> '04') THEN 
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
                IF c_Pseudosub%ISOPEN THEN
                    IF NVL(tPseudoSwitchDetailsTbl.SubscriptionSourceId, '~') <> '~' THEN
                        --l_utdtxn04.v_consolidatedtxntbl.SourceID := tPseudoSwitchDetailsTbl.SubscriptionSourceId;
                        l_utdtxn04.v_consolidatedtxntbl.SourceID := NULL;
                    END IF;
                    dbg('---------------A2---------------');
                    IF tFromFundBaseCcy <> tToFundBaseCcy AND tCOEApplied = 0 THEN
                        dbg('---------------A3---------------');
                        IF tPseudoSwitchDetailsTbl.OverrideExchangeRate = 'Y' THEN
                            IF tPseudoSwitchDetailsTbl.ExchangeRateStatus = 'C' THEN
                                l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED             := tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED;
                                l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO            := tPseudoSwitchDetailsTbl.EXCHANGERATESERIALNO;
                                l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden           := tPseudoSwitchDetailsTbl.ExchangeRateOverriden;
                                --l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO := tPseudoSwitchDetailsTbl.EXCHANGERATEOVERRIDDENSERIALNO;
                                l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO   := NULL;
                            END IF;

                            dbg('---------------A4---------------');
                            IF tPriceCurrencyParam = 0 THEN
                                IF tToCcyRoundTrunc = 'R' THEN
                                    l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED *
                                    EachRec.SettlementAmtInFBCcy,
                                    tToCcyNoOfDec);
                                ELSIF tToCcyRoundTrunc = 'T' THEN
                                    l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED *
                                    EachRec.SettlementAmtInFBCcy,
                                    tToCcyNoOfDec);
                                END IF;
                            ELSE
                                IF tToCcyRoundTrunc = 'R' THEN
                                    l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED *
                                    EachRec.SettlementAmtInPRCcy,
                                    tToCcyNoOfDec);
                                ELSIF tToCcyRoundTrunc = 'T' THEN
                                    l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED *
                                    EachRec.SettlementAmtInPRCcy,
                                    tToCcyNoOfDec);
                                END IF;
                            END IF;

                            dbg('---------------A5---------------');
                            IF tPseudoSwitchDetailsTbl.ExchangeRateStatus = 'C' THEN
                                l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED             := tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED;
                                l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO            := tPseudoSwitchDetailsTbl.EXCHANGERATESERIALNO;
                                l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden           := tPseudoSwitchDetailsTbl.ExchangeRateOverriden;
                                --l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO := tPseudoSwitchDetailsTbl.EXCHANGERATEOVERRIDDENSERIALNO;
                                l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO   := NULL;
                            END IF;
                                l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate := tPseudoSwitchDetailsTbl.OverrideExchangeRate;
                        ELSE
                            dbg('cbv l_utdtxn04.v_consolidatedtxntbl.SourceID:' || l_utdtxn04.v_consolidatedtxntbl.SourceID);
                            dbg('---------------A6---------------');
                            IF tPriceCurrencyParam = 0 THEN

                                PkgMCcyBatch.spCalcExchAmt(tFromFundBaseCcy,
                                                            tToFundBaseCcy,
                                                            l_utdtxn04.v_consolidatedtxntbl.SourceID,
                                                            EachRec.SettlementAmtInFBCcy,
                                                            tblnRoundTruncate,
                                                            l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
                                                            ipAppDate,
                                                            'E',
                                                            tKeyString,
                                                            'SYSTEM',
                                                            l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED,
                                                            l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED,
                                                            l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT,
                                                            tstrRateType,
                                                            tstrBuySRCSerialNo,
                                                            tstrSellSRCSerialNo,
                                                            tstrDerivedSRCSerialNo,
                                                            opErrorCode,
                                                            opErrorNumber,
                                                            opErrorMsg,
                                                            tstrErrorProc);

                            ELSE
                                dbg('---------------A7---------------');
                                PkgMCcyBatch.spCalcExchAmt(tFromFundBaseCcy,
                                                            tToFundBaseCcy,
                                                            l_utdtxn04.v_consolidatedtxntbl.SourceID,
                                                            EachRec.SettlementAmtInPRCcy,
                                                            tblnRoundTruncate,
                                                            l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
                                                            ipAppDate,
                                                            'E',
                                                            tKeyString,
                                                            'SYSTEM',
                                                            l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED,
                                                            l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED,
                                                            l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT,
                                                            tstrRateType,
                                                            tstrBuySRCSerialNo,
                                                            tstrSellSRCSerialNo,
                                                            tstrDerivedSRCSerialNo,
                                                            opErrorCode,
                                                            opErrorNumber,
                                                            opErrorMsg,
                                                            tstrErrorProc);
                            END IF;

                            dbg('---------------A8---------------');
                            IF opErrorCode <> 'I-SUCCESS' THEN
                                dbg('Error during call to PkgMCcyBatch.spCalcExchAmt');
                                dbg('Error Code Is :' || opErrorCode);
                                dbg('Error Msg Is  :' || opErrorMsg);
                                RAISE BODExcep;
                            END IF;
                            dbg('Str Rate Type :' || tstrRateType);
                            dbg('tstrBuySRCSerialNo :' || tstrBuySRCSerialNo);
                            dbg('tstrSellSRCSerialNo :' || tstrSellSRCSerialNo);
                            dbg('tstrDerivedSRCSerialNo :' || tstrDerivedSRCSerialNo);

                            dbg('AMOUNT:' || l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED);
                            dbg('---------------A9---------------');
                            IF tstrRateType = 'B' THEN
                                l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO := tstrBuySRCSerialNo;
                            ELSIF tstrRateType = 'S' THEN
                                l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO := tstrSellSRCSerialNo;
                            ELSIF tstrRateType = 'D' THEN
                                l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO := tstrDerivedSRCSerialNo;
                            END IF;
                            l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden := NULL;
                            IF tToCcyRoundTrunc = 'R' THEN
                                l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED, tToCcyNoOfDec);
                            ELSIF tToCcyRoundTrunc = 'T' THEN
                                l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED, tToCcyNoOfDec);
                            END IF;
                            dbg('The Exchange Rate is :' || l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED);
                            dbg('The Amount Applied is:' || l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED);
                            dbg('The Euro Equivlent is:' || l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT);
                            dbg('The Exchange rate serial no :' || l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO);
                        END IF;
                    END IF;
                    dbg('---------------A10---------------');

                    IF tPseudoCmnPriceDt IS NULL THEN
                        spCmnCheckClientCtry('PSEUDOCMNPRICE', tPseudoCmnPriceDt, ipModuleId);
                    END IF;

                    IF NVL(EachRec.OverrideSwitchInPriceDate,'N') = 'N' THEN  
                        IF tPseudoCmnPriceDt = 0 THEN

                            l_utdtxn04.v_consolidatedtxntbl.FromPriceDate := tPseudoSwitchDetailsTbl.SubscriptionPriceDate;

                            IF sfFmgIsHoliday(to_char(l_utdtxn04.v_consolidatedtxntbl.FromPriceDate, 'dd/mm/yyyy'),l_utdtxn04.v_consolidatedtxntbl.FundID,'F') THEN
                            
                                dbg('FromPriceDate ' || l_utdtxn04.v_consolidatedtxntbl.FromPriceDate || ' turned out to be a Holiday!');
                                SELECT MAX(RuleEffectiveDate)
                                    INTO tRuleEffectiveDate
                                FROM FundDemoGraphicsTbl
                                WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                                    AND Record_Stat = 'O'
                                    AND Once_Auth = 'Y'
                                    AND RuleEffectiveDate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate;

                                SELECT ForwardPricing
                                    INTO tForwardPricing
                                FROM SpecificFundPriceDateSetupTbl
                                WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                                    AND RuleEffectiveDate = tRuleEffectiveDate
                                    AND TransactionType = l_utdtxn04.v_consolidatedtxntbl.TransactionType
                                    AND ROWNUM = 1;

                                IF tForwardPricing <> 0 THEN
                                    dbg('Forward Pricing ');
                                    IF tPSInPriceAfterPsOut IS NULL THEN
                                        spCmnCheckClientCtry('PSINDATEAFTROUT', tPSInPriceAfterPsOut, ipModuleID);
                                    END IF;
                                    
                                    IF tPSInPriceAfterPsOut <> 0 THEN
                                            dbg('Inside PSIn Price After PsOut here :' || EachRec.FundID || '::' || l_utdtxn04.v_consolidatedtxntbl.FundID);
                                            spGetPseudoSwitchLag_h_Custom(EachRec.FundID,
                                                                          l_utdtxn04.v_consolidatedtxntbl.FundID,
                                                                          tSwitchLag,
                                                                          tPSLagOption,
                                                                          tCalendarBasis,
                                                                          tDateDerivationBasic
																		  );

                                            dbg('After spGetPseudoSwitchLag');

                                            IF tPSLagOption = 'T' THEN
                                                tPSLagDate := EachRec.TransactionDate;
                                            ELSIF tPSLagOption = 'P' THEN
                                                tPSLagDate := EachRec.FromPriceDate;
                                            IF tPSLagDate IS NULL THEN
                                                DBG('Dealing date is null.');
                                                FOR EachCur IN cur_Allocation(EachRec.TransactionNumber)
                                                LOOP
                                                    tPSLagDate := EachCur.PriceDate;
                                                END LOOP;
                                                END IF;
                                            ELSIF tPSLagOption = 'D' THEN
                                                tPSLagDate := EachRec.DealingDate;
                                            ELSIF tPSLagOption = 'S' THEN
                                                tPSLagDate := EachRec.SettlementDate;
                                            END IF;

                                            IF NVL(tPSLagOption,'N') = 'N' THEN
                                                tPSOutPriceDate := EachRec.FromPriceDate;
                                            ELSE
                                                IF tCalendarBasis <> 'C' THEN
                                                    IF tCalendarBasis = 'S' THEN
                                                        tHolidayEntityType := 'S';
                                                        tHolidayEntityID   := 'SYSTEM';
                                                    ELSIF tCalendarBasis = 'M' THEN
                                                        tHolidayEntityType := 'M';
                                                        SELECT AMCID
                                                            INTO tHolidayEntityID
                                                        FROM FundDemoGraphicsTbl
                                                        WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                                                        AND LatestRule <> 0;
                                                        DBG('tHolidayEntityID..' || tHolidayEntityID);
                                                    ELSIF tCalendarBasis = 'F' THEN
                                                        tHolidayEntityType := 'F';
                                                        tHolidayEntityID   := l_utdtxn04.v_consolidatedtxntbl.FundID;
                                                    END IF;

                                                    DBG('tPSLagDate ..' || tPSLagDate);
                                                    DBG(' tSwitchLag : ' || tSwitchLag || ' ' || 'tPSLagDate : ' || tPSLagDate || ' ' || 'tHolidayEntityID : ' ||
                                                    tHolidayEntityID || ' ' || ' tHolidayEntityType : ' || tHolidayEntityType || ' ' || ' tCalendarBasis : ' ||
                                                    tCalendarBasis);
                                                    spFmgGetNextWorkDate(tPSLagDate,        --ipCurrentDate
                                                                        tSwitchLag,         --ipNumberOfDays
                                                                        tNextWorkDate,      --opNextWorkingDate
                                                                        opErrorCode,        --opErrorCode
                                                                        opErrorMsg,         --opErrorMsg
                                                                        ipModuleID,         --ipModuleID
                                                                        tHolidayEntityID,   --ipEntityId
                                                                        tHolidayEntityType  --ipEntityType
                                                                        );
                                                    IF opErrorCode <> 'I-SUCCESS' THEN
                                                    RAISE BODExcep;
                                                    END IF;

                                                    DBG('tNextWorkDate..' || tNextWorkDate);
                                                    tPSOutPriceDate := tNextWorkDate;
                                                ELSE
                                                    tPSOutPriceDate := tPSLagDate + tSwitchLag;
                                            END IF;

                                            spFMGGetCalendarDetails(tPSOutPriceDate, --ipAppDate
                                            1, --ipNumberOfDaysPre
                                            1, --ipNumberOfDaysNext
                                            ipModuleID, --ipModuleId
                                            tHoliday, --opHoliday
                                            tPreviousWorkDate, --opPrevWorkDate
                                            tNextWorkDate, --opNextWorkDate
                                            opErrorCode, --opErrCode
                                            opErrorMsg, --opErrDescription
                                            l_utdtxn04.v_consolidatedtxntbl.FundID, --ipEntityId
                                            'F' --ipEntityType
                                            );

                                            IF opErrorCode <> 'I-SUCCESS' THEN
                                                RAISE BODExcep;
                                            END IF;

                                            IF tholiday <> 0 THEN
                                                tPSOutPriceDate := tNextWorkDate;
                                            END IF;
                                        END IF; 
                                    ELSE
                                        tPSOutPriceDate := l_utdtxn04.v_consolidatedtxntbl.TransactionDate;
                                    END IF;
                                    dbg('Getting New priceDate for :' || tPSOutPriceDate);
                                    spCmnGetPriceDates (tPSOutPriceDate,
                                                        ipModuleID,
                                                        l_utdtxn04.v_consolidatedtxntbl.FundID,
                                                        tRuleEffectiveDate,
                                                        '02',
                                                        l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
                                                        'D',
                                                        opErrorCode,
                                                        opErrorMsg,
                                                        opErrorNumber,
                                                        tstrErrorProc,
                                                        l_utdtxn04.v_consolidatedtxntbl.FromPriceDate,
                                                        tValidPrice
                                                        );

                                    dbg('tValidPrice ' || tValidPrice);
                                    dbg('SubPriceDate ' || l_utdtxn04.v_consolidatedtxntbl.FromPriceDate);

                                    IF pkgError.ErrorCode != 'I-SUCCESS' OR tValidPrice = 'N' THEN
                                        pkgError.ErrorCode     := 'E-INVFROMPRICEDATE';
                                        pkgError.Description   := 'Not a valid FROM Price date for the Fund';
                                        pkgError.ErrorNumber   := 90083;
                                        pkgError.ProcedureName := 'sfValidatePriceBasis';
                                        pr_log_error(g_function_id, g_Source, pkgError.ErrorCode, pkgError.Description); 
                                        RAISE BODExcep;
                                    END IF;
                                END IF; --IF tForwardPricing <> 0 THEN
                            END IF; --IF sfFmgIsHoliday
                        END IF;
                    END IF;  

                    IF tPseudoSwitchDetailsTbl.SubscriptionSettlementDate IS NOT NULL THEN
                        l_utdtxn04.v_consolidatedtxntbl.SettlementDate := tPseudoSwitchDetailsTbl.SubscriptionSettlementDate;
                    END IF;
                END IF;
                CLOSE c_Pseudosub;
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
				END IF;	
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
				
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
				--Filling Exchange rate details for 04 similar to original txn
				IF (l_utdtxn04.v_consolidatedtxntbl.TransactionType = '04') THEN 
				dbg('Exchange details for O4');
					IF eachrec.OverrideExchangeRate = 'Y' THEN
						IF eachrec.ExchangeRateStatus = 'C' THEN
							l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED             := eachrec.EXCHANGERATEAPPLIED;
							l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO            := eachrec.EXCHANGERATESERIALNO;
							l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden           := eachrec.ExchangeRateOverriden;
							l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO   := NULL;
						END IF;
						IF tPriceCurrencyParam = 0 THEN
							IF tToCcyRoundTrunc = 'R' THEN
								l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(eachrec.EXCHANGERATEAPPLIED *
								EachRec.SettlementAmtInFBCcy,
								tToCcyNoOfDec);
							ELSIF tToCcyRoundTrunc = 'T' THEN
								l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(eachrec.EXCHANGERATEAPPLIED *
								EachRec.SettlementAmtInFBCcy,
								tToCcyNoOfDec);
							END IF;
						ELSE
							IF tToCcyRoundTrunc = 'R' THEN
								l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(eachrec.EXCHANGERATEAPPLIED *
								EachRec.SettlementAmtInPRCcy,
								tToCcyNoOfDec);
							ELSIF tToCcyRoundTrunc = 'T' THEN
								l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(eachrec.EXCHANGERATEAPPLIED *
								EachRec.SettlementAmtInPRCcy,
								tToCcyNoOfDec);
							END IF;
						END IF;

						IF eachrec.ExchangeRateStatus = 'C' THEN
							l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED             := EachRec.EXCHANGERATEAPPLIED;
							l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO            := EachRec.EXCHANGERATESERIALNO;
							l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden           := EachRec.ExchangeRateOverriden;
							l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO   := NULL;
						END IF;
							l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate := eachrec.OverrideExchangeRate;
					END IF;
					
					IF tPriceCurrencyParam = 0 THEN
						PkgMCcyBatch.spCalcExchAmt(tFromFundBaseCcy,
													tToFundBaseCcy,
													l_utdtxn04.v_consolidatedtxntbl.SourceID,
													EachRec.SettlementAmtInFBCcy,
													tblnRoundTruncate,
													l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
													ipAppDate,
													'E',
													tKeyString,
													'SYSTEM',
													l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED,
													l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED,
													l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT,
													tstrRateType,
													tstrBuySRCSerialNo,
													tstrSellSRCSerialNo,
													tstrDerivedSRCSerialNo,
													opErrorCode,
													opErrorNumber,
													opErrorMsg,
													tstrErrorProc);
					ELSE
						PkgMCcyBatch.spCalcExchAmt(tFromFundBaseCcy,
													tToFundBaseCcy,
													l_utdtxn04.v_consolidatedtxntbl.SourceID,
													EachRec.SettlementAmtInPRCcy,
													tblnRoundTruncate,
													l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
													ipAppDate,
													'E',
													tKeyString,
													'SYSTEM',
													l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED,
													l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED,
													l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT,
													tstrRateType,
													tstrBuySRCSerialNo,
													tstrSellSRCSerialNo,
													tstrDerivedSRCSerialNo,
													opErrorCode,
													opErrorNumber,
													opErrorMsg,
													tstrErrorProc);
					END IF;
					IF opErrorCode <> 'I-SUCCESS' THEN
						dbg('Error during call to PkgMCcyBatch.spCalcExchAmt');
						dbg('Error Code Is :' || opErrorCode);
						dbg('Error Msg Is  :' || opErrorMsg);
						RAISE BODExcep;
					END IF;
					dbg('Str Rate Type :' || tstrRateType);
					dbg('tstrBuySRCSerialNo :' || tstrBuySRCSerialNo);
					dbg('tstrSellSRCSerialNo :' || tstrSellSRCSerialNo);
					dbg('tstrDerivedSRCSerialNo :' || tstrDerivedSRCSerialNo);

					dbg('AMOUNT:' || l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED);
					dbg('---------------A9---------------');
					IF tstrRateType = 'B' THEN
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO := tstrBuySRCSerialNo;
					ELSIF tstrRateType = 'S' THEN
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO := tstrSellSRCSerialNo;
					ELSIF tstrRateType = 'D' THEN
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO := tstrDerivedSRCSerialNo;
					END IF;
					l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden := NULL;
					IF tToCcyRoundTrunc = 'R' THEN
						l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED, tToCcyNoOfDec);
					ELSIF tToCcyRoundTrunc = 'T' THEN
						l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED, tToCcyNoOfDec);
					END IF;
					dbg('The Exchange Rate is :' || l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED);
					dbg('The Amount Applied is:' || l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED);
					dbg('The Euro Equivlent is:' || l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT);
					dbg('The Exchange rate serial no :' || l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO);
					l_utdtxn04.v_consolidatedtxntbl.FromPriceDate := Eachrec.FromPriceDate;
				END IF;				
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: 	END		
                BEGIN
				    --FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
                    --SELECT NVL(Otherinfo8, 'N')
					SELECT NVL(DefaultPaymentDetlSwitchOutFnd, 'N')
                        INTO tDefaultSettlmentDet
                    --FROM FundAddinfotbl
					FROM FundCustomInfoTbl_Custom
					--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: End
                    WHERE FundID = EachRec.SubscriptionFundID
                    AND RuleeffectiveDate = (SELECT MAX(RuleEffectiveDate)
                        FROM FundDemoGraphicsTbl
                    WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                        AND RuleEffectiveDate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate
                        AND Record_Stat = 'O'
                        AND Once_Auth = 'Y');

                EXCEPTION
                    WHEN NO_DATA_FOUND THEN
                        tDefaultSettlmentDet := 'N';
                    WHEN TOO_MANY_ROWS THEN
                        tDefaultSettlmentDet := 'N';
                END;

                spCmnCheckClientCtry('AMHKSPECNODEFT', tAMHKSPECNODEFT, ipmoduleid);

                SELECT MAX(RuleEffectiveDate)
                    INTO truleeffectivedate
                FROM FundDemoGraphicsTbl
                    WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
                    AND RuleEffectiveDate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate;

                spSpecificFundPrice(l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
                                    l_utdtxn04.v_consolidatedtxntbl.FundID,
                                    truleeffectivedate,
                                    l_utdtxn04.v_consolidatedtxntbl.TransactionType,
                                    l_utdtxn04.v_consolidatedtxntbl.FromPriceDate,
                                    ipModuleID,
                                    opErrorCode,
                                    opErrorMsg,
                                    opErrorNumber,
                                    opErrorProc,
                                    l_utdtxn04.v_consolidatedtxntbl.DealingDate
                                    );
                IF l_utdtxn04.v_consolidatedtxntbl.DealingDate IS NULL THEN
                    l_utdtxn04.v_consolidatedtxntbl.DealingDate := l_utdtxn04.v_consolidatedtxntbl.FromPriceDate;
                END IF;
                dbg('Dealing Date is :' || l_utdtxn04.v_consolidatedtxntbl.DealingDate);

                BEGIN
                    SELECT AllKycReceived
                        INTO l_utdtxn04.v_consolidatedtxntbl.KYCReceived
                    FROM UnitholderDetailTbl a
                    WHERE UnitHolderID = l_utdtxn04.v_consolidatedtxntbl.UnitHolderID

                    AND EXISTS (SELECT 1
                    FROM UnitHolderTbl b
                    WHERE b.UnitHolderID = a.UnitHolderID
                    AND b.Record_Stat = 'O'
                    AND b.Once_Auth = 'Y')
                    AND ROWNUM = 1;
                    
                EXCEPTION
                    WHEN OTHERS THEN
                        l_utdtxn04.v_consolidatedtxntbl.KYCReceived := 0;
                END;

                dbg('Before setting Load Override details');
                FOR EachLoadOverrideRec IN c_PseudoLoadOverrideInfo(EachRec.SubscriptionFundID, EachRec.TransactionNumber)
                LOOP
                    spSetLoadOverRideData(EachLoadOverrideRec.LoadId,
                    EachLoadOverrideRec.FundID,
                    EachLoadOverrideRec.ChangeType,
                    EachLoadOverrideRec.ChangeValue,
                    EachLoadOverrideRec.GroupId
                    );
                END LOOP;

                dbg('Load Override details Count:' || l_utdtxn04.v_overridereturnvaluestbl.COUNT);
                dbg('Before setting Derived Load Override details');

                FOR EachDerLoadOverrideRec IN c_PseudoLoadDerOverrideInfo(EachRec.SubscriptionFundID, EachRec.TransactionNumber)
                LOOP
                    spSetDeriveLoadOverrideData(EachDerLoadOverrideRec.DerivedLoadID,
                    EachDerLoadOverrideRec.FundID,
                    EachDerLoadOverrideRec.ParentLoadId,
                    EachDerLoadOverrideRec.DerChangeType,
                    EachDerLoadOverrideRec.DerChangeValue
                    );
                END LOOP;
                dbg('Derived Load Override details Count:' || l_utdtxn04.v_derivedoverrideretvaltbl.COUNT);

                SPfILLlOADoVERRIDEdETAILS(EachRec.UnitHolderID, EachRec.SubscriptionFundID, EachRec.CIFNumber, EachRec.TransactionDate);
                spFillDerivedLODetails(EachRec.UnitHolderID, EachRec.SubscriptionFundID, EachRec.CIFNumber, EachRec.TransactionDate);
				
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: STARTS
				-- Load details for '04' 
				IF (l_utdtxn04.v_consolidatedtxntbl.TransactionType = '04') THEN
					dbg('Before setting Load Override details for NS'); 
					FOR EachLoadOverrideretRec IN c_LoadOverrideretInfo(EachRec.FundID, EachRec.TransactionNumber)
					LOOP
						spSetLoadOverRideData(EachLoadOverrideretRec.LoadId,
						EachLoadOverrideretRec.FundID,
						EachLoadOverrideretRec.ChangeType,
						EachLoadOverrideretRec.ChangeValue,
						EachLoadOverrideretRec.GroupId
						);
					END LOOP;
					dbg('Load Override details Count for NS:' || l_utdtxn04.v_overridereturnvaluestbl.COUNT);
					
					dbg('Before setting Derived Load Override details for NS');
					FOR EachDerLoadOverrideretRec IN c_DerLoadOverrideretInfo(EachRec.FundID, EachRec.TransactionNumber)
					LOOP
						spSetDeriveLoadOverrideData(EachDerLoadOverrideretRec.DerivedLoadID,
						EachDerLoadOverrideretRec.FundID,
						EachDerLoadOverrideretRec.ParentLoadId,
						EachDerLoadOverrideretRec.ChangeType,
						EachDerLoadOverrideretRec.ChangeValue
						);
					END LOOP;
					dbg('Derived Load Override details Count For NS:' || l_utdtxn04.v_derivedoverrideretvaltbl.COUNT);
				END IF;
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END		

                dbg('Before calling PkgSettlementProcess.sfInitializePlsqlStructures');
                dbg('After calling PkgSettlementProcess.sfInitializePlsqlStructures');

                IF tDefaultSettlmentDet = 'Y' THEN
                    SELECT PaidDate, SettlementDueDate, PaymentDate, AutoSettlement
                        INTO tPaidDate, tSettlementDueDate, tPaymentDate, tAutoSettlement
                    FROM TxnSettlementTbl a
                    WHERE TransactionNumber = EachRec.TransactionNumber
                        AND Record_Stat = 'O'
                        AND Once_Auth = 'Y'
                        AND SysReferenceNumber = (SELECT MIN(SysReferenceNumber)
                    FROM TxnSettlementTbl b
                    WHERE a.TransactionNumber = b.TransactionNumber
                        AND SettlementStatus <> 'R'
                        AND Record_Stat = 'O'
                        AND Once_Auth = 'Y');
                    l_utdtxn04.v_consolidatedtxntbl.SettlementDate := tSettlementDueDate;
                END IF;

                tCount := l_utdtxn04.v_txnsettlementtbl.COUNT + 1 ; 
                dbg('tCount = ' || tCount);
                l_utdtxn04.v_txnsettlementtbl(tCount).TransactionNumber             := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ProductID                     := l_utdtxn04.v_consolidatedtxntbl.ProductID;
                l_utdtxn04.v_txnsettlementtbl(tCount).PolicyNumber                  := l_utdtxn04.v_consolidatedtxntbl.PolicyNumber;
                l_utdtxn04.v_txnsettlementtbl(tCount).Sysreferencenumber            := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).UnitHolderID                  := l_utdtxn04.v_consolidatedtxntbl.UnitHolderID;
                l_utdtxn04.v_txnsettlementtbl(tCount).Auth_Stat                     := 'U';
                --l_utdtxn04.v_txnsettlementtbl(tCount).paymentreferencenumber      := 'PY' || l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber; -- Ahamed
                l_utdtxn04.v_txnsettlementtbl(tCount).paymentreferencenumber        := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).PaymentMode                   := l_utdtxn04.v_consolidatedtxntbl.PaymentMode;
                l_utdtxn04.v_txnsettlementtbl(tCount).SubPaymentMode                := l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode;
                l_utdtxn04.v_txnsettlementtbl(tCount).paymentcurrency               := tFromFundBaseCcy;
                IF tDefaultSettlmentDet = 'Y' THEN
                    l_utdtxn04.v_txnsettlementtbl(tCount).paymentdate               := tPaymentDate;
                ELSE
                    l_utdtxn04.v_txnsettlementtbl(tCount).paymentdate               := l_utdtxn04.v_consolidatedtxntbl.TransactionDate;
                END IF;
                l_utdtxn04.v_txnsettlementtbl(tCount).paymentamount                 := NVL(l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount, 0);
                l_utdtxn04.v_txnsettlementtbl(tCount).bankcharges                   := 0;
                l_utdtxn04.v_txnsettlementtbl(tCount).paymentcharges                := 0;
                --l_utdtxn04.v_txnsettlementtbl(tCount).exchangeratesource          := l_utdtxn04.v_consolidatedtxntbl.SourceID;
                l_utdtxn04.v_txnsettlementtbl(tCount).exchangeratesource            := NULL;
                --l_utdtxn04.v_txnsettlementtbl(tCount).exchangerate                := l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED;
                l_utdtxn04.v_txnsettlementtbl(tCount).exchangerate                  := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).paymentfbctxnamount           := l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED;
                l_utdtxn04.v_txnsettlementtbl(tCount).settlementduedate             := NULL;
                IF tDefaultSettlmentDet = 'Y' THEN
                    l_utdtxn04.v_txnsettlementtbl(tCount).autosettlement            := tautosettlement;
                ELSE
                    l_utdtxn04.v_txnsettlementtbl(tCount).autosettlement            := 0;
                END IF;
                l_utdtxn04.v_txnsettlementtbl(tCount).PaymentStatus                 := 'A'; 
                l_utdtxn04.v_consolidatedtxntbl.PAYMENTALLOWED                      := '1';
                l_utdtxn04.v_txnsettlementtbl(tCount).settlementmethod              := 'GA';
                IF l_utdtxn04.v_txnsettlementtbl(tCount).SubPaymentMode IN ('C', 'F') THEN
                    l_utdtxn04.v_txnsettlementtbl(tCount).settlementstatus          := 'S';
                IF tDefaultSettlmentDet = 'N' THEN
                    l_utdtxn04.v_txnsettlementtbl(tCount).paiddate                  := l_utdtxn04.v_consolidatedtxntbl.TransactionDate;
                ELSE
                    l_utdtxn04.v_txnsettlementtbl(tCount).paiddate                  := tPaidDate;
                END IF;
                ELSE
                    l_utdtxn04.v_txnsettlementtbl(tCount).settlementstatus          := 'N';
                IF tDefaultSettlmentDet = 'N' THEN

                l_utdtxn04.v_txnsettlementtbl(tCount).paiddate                      := NULL;
                ELSE
                    l_utdtxn04.v_txnsettlementtbl(tCount).paiddate                  := tPaidDate;
                END IF;
                END IF;
                dbg('Calling PkgSettlementProcess.spGetSettlementDueDate');

                IF tDefaultSettlmentDet = 'N' THEN
                    pkgSettlementProcess.pkgTxnInformation.CommunicationMode := l_utdtxn04.v_consolidatedtxntbl.CommunicationMode;
                    pkgSettlementProcess.spGetSettlementDueDate(l_utdtxn04.v_txnsettlementtbl(tCount).SubPaymentMode,
                    l_utdtxn04.v_consolidatedtxntbl.TransactionType,
                    l_utdtxn04.v_txnsettlementtbl(tCount).PaymentDate,
                    l_utdtxn04.v_consolidatedtxntbl.FundID,
                    l_utdtxn04.v_consolidatedtxntbl.UnitHolderID,
                    l_utdtxn04.v_consolidatedtxntbl.DealingDate,
                    l_utdtxn04.v_txnsettlementtbl(tCount).PaymentCurrency,
                    l_utdtxn04.v_consolidatedtxntbl.ModuleID,
                    NVL(tAgentCode, l_utdtxn04.v_consolidatedtxntbl.AgentCode),
                    l_utdtxn04.v_consolidatedtxntbl.Maker_ID,
                    ipAppDate,
                    l_utdtxn04.v_consolidatedtxntbl.BranchCode,
                    opErrorCode,
                    opErrorMsg,
                    opErrorNumber,
                    tstrErrorProc,
                    l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate,
                    l_utdtxn04.v_consolidatedtxntbl.RefType 
                    );
                ELSE
                    IF tAMHKSPECNODEFT <> 0 THEN
                        pkgSettlementProcess.pkgTxnInformation.CommunicationMode := l_utdtxn04.v_consolidatedtxntbl.CommunicationMode;
                        pkgSettlementProcess.spGetSettlementDueDate(l_utdtxn04.v_txnsettlementtbl(tCount).SubPaymentMode,
                        l_utdtxn04.v_consolidatedtxntbl.TransactionType,
                        l_utdtxn04.v_txnsettlementtbl(tCount).PaymentDate,
                        l_utdtxn04.v_consolidatedtxntbl.FundID,
                        l_utdtxn04.v_consolidatedtxntbl.UnitHolderID,
                        l_utdtxn04.v_consolidatedtxntbl.DealingDate,
                        l_utdtxn04.v_txnsettlementtbl(tCount).PaymentCurrency,
                        l_utdtxn04.v_consolidatedtxntbl.ModuleID,
                        NVL(tAgentCode, l_utdtxn04.v_consolidatedtxntbl.AgentCode),
                        l_utdtxn04.v_consolidatedtxntbl.Maker_ID,
                        ipAppDate,
                        l_utdtxn04.v_consolidatedtxntbl.BranchCode,
                        opErrorCode,
                        opErrorMsg,
                        opErrorNumber,
                        tstrErrorProc,
                        l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate,
                        l_utdtxn04.v_consolidatedtxntbl.RefType --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
                        );
                    ELSE
                        l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate := tSettlementDueDate;
                    END IF;
                END IF;

                IF tPseudoSwitchDetailsTbl.SubscriptionSettlementDate IS NOT NULL AND l_utdtxn04.v_consolidatedtxntbl.CommunicationMode = 'NS' THEN
                    l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate := tPseudoSwitchDetailsTbl.SubscriptionSettlementDate;
                END IF;
                l_utdtxn04.v_consolidatedtxntbl.SettlementDate := l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate;
                dbg('tErrorCode   = ' || opErrorCode);
                dbg('tErrorMsg    = ' || opErrorMsg);
                dbg('l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate = ' || l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate);
                l_utdtxn04.v_txnsettlementtbl(tCount).settlementat              := 'FBC';
                l_utdtxn04.v_txnsettlementtbl(tCount).ChequeDate                := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ChequeNumber              := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).chequecurrency            := tFromFundBaseCcy;

                dbg('SAL IF Price Ccy available in PkgGenPseudoSwitch: tPriceCurrencyParam: ' || tPriceCurrencyParam ||
                ' AND l_utdtxn04.v_consolidatedtxntbl.PriceCurrency: ' || l_utdtxn04.v_consolidatedtxntbl.PriceCurrency);
                IF tPriceCurrencyParam <> 0 AND l_utdtxn04.v_consolidatedtxntbl.PriceCurrency IS NOT NULL THEN
                    l_utdtxn04.v_txnsettlementtbl(tCount).chequeamount             := EachRec.SettlementAmtInPRCcy;
                ELSE
                    l_utdtxn04.v_txnsettlementtbl(tCount).chequeamount             := EachRec.SettlementAmtInFBCcy;
                END IF;

                l_utdtxn04.v_txnsettlementtbl(tCount).DraweeBankCode                := tDraweeBankCode;
                l_utdtxn04.v_txnsettlementtbl(tCount).DraweeBranchName              := tTransferBranchCode;
                l_utdtxn04.v_txnsettlementtbl(tCount).PaymentRemarks                := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).PaymentType                   := tPaymentType;
                l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyAddress             := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyAddressLine1        := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyAddressLine2        := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyAddressLine3        := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyAddressLine4        := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyBICCode             := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyCountryCode         := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyPaymentReference    := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).thirdpartystate               := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyUSState             := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyZipCode             := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).TransferAccountCurrency       := tTransferAccountCurrency;
                l_utdtxn04.v_txnsettlementtbl(tCount).TransferAccountHolderName     := tTransferAccountHolderName;
                l_utdtxn04.v_txnsettlementtbl(tCount).TransferAccountNumber         := tTransferAccountNumber;
                l_utdtxn04.v_txnsettlementtbl(tCount).TransferAccountType           := tTransferAccountType;
                l_utdtxn04.v_txnsettlementtbl(tCount).TransferBranchCode            := tTransferBranchCode;
                l_utdtxn04.v_txnsettlementtbl(tCount).transferreferencenumber       := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).creditcardrefno               := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).inkindpaymentdetails          := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).paymentaddressdetails         := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).oldpaymentreferenceno         := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).Maker_ID                      := 'SYSTEM';
                l_utdtxn04.v_txnsettlementtbl(tCount).Maker_Dt_Stamp                := ipAppDate;
                l_utdtxn04.v_txnsettlementtbl(tCount).Mod_No                        := 1;
                l_utdtxn04.v_txnsettlementtbl(tCount).lastmodifieduser              := 'SYSTEM';
                l_utdtxn04.v_txnsettlementtbl(tCount).lastmodifieddate              := ipAppDate;
                dbg('---------------Settlement Information Collected Successfully---------------');
                dbg('l_utdtxn04.v_txnsettlementtbl.TransactionNumber.Count =' || l_utdtxn04.v_txnsettlementtbl(tCount).TransactionNumber);
                l_utdtxn04.v_txnsettlementtbl(tCount).PAID                          := NULL; -- Ahamed
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
				IF(l_utdtxn04.v_consolidatedtxntbl.Transactiontype = '04' AND l_utdtxn04.v_consolidatedtxntbl.RefType = 'FM')THEN
					l_utdtxn04.v_txnsettlementtbl(tCount).PAID          			:= 0;
					l_utdtxn04.v_txnsettlementtbl(tCount).chequecurrency   			:= NULL;
				END IF;
				--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
                l_utdtxn04.v_txnsettlementtbl(tCount).EntityID                      := l_utdtxn04.v_consolidatedtxntbl.EntityID;
                l_utdtxn04.v_txnsettlementtbl(tCount).UHBICCODE                     := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).EntityType                    := l_utdtxn04.v_consolidatedtxntbl.EntityType;
                l_utdtxn04.v_txnsettlementtbl(tCount).paymentAlternateamount        := 0;
                l_utdtxn04.v_txnsettlementtbl(tCount).Clearingstatus                := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).SWIFTFORMAT                   := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).BANKCHARGED                   := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARY                   := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD1               := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD2               := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD3               := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYBICCODE            := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYACCTNO             := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYCODE               := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYINFO               := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARY                  := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD1              := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD2              := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD3              := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYBICCODE           := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYACCTNO            := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYCODE              := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYINFO              := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).FURTHERCREDITNAME             := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).FURTHERCREDITACCTNO           := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).REFERENCE1                    := NULL;
                l_utdtxn04.v_txnsettlementtbl(tCount).REFERENCE2                    := NULL;
                IF l_utdtxn04.v_consolidatedtxntbl.PaymentMode = 'T' THEN
                    l_utdtxn04.v_txnsettlementtbl(tCount).SWIFTFORMAT               := tUHBankDetailsRec.SWIFTFORMAT;
                    l_utdtxn04.v_txnsettlementtbl(tCount).BANKCHARGED               := tUHBankDetailsRec.BANKCHARGED;
                    l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARY               := tUHBankDetailsRec.BENEFICIARY;
                    l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD1           := tUHBankDetailsRec.BENEFICIARYADD1;
                    l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD2           := tUHBankDetailsRec.BENEFICIARYADD2;
                    l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD3           := tUHBankDetailsRec.BENEFICIARYADD3;
                    l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYBICCODE        := tUHBankDetailsRec.BENEFICIARYBICCODE;
                    l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYACCTNO         := tUHBankDetailsRec.BENEFICIARYACCTNO;
                    l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYCODE           := tUHBankDetailsRec.BENEFICIARYCODE;
                    l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYINFO           := tUHBankDetailsRec.BENEFICIARYINFO;
                    l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARY              := tUHBankDetailsRec.INTERMEDIARY;
                    l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD1          := tUHBankDetailsRec.INTERMEDIARYADD1;
                    l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD2          := tUHBankDetailsRec.INTERMEDIARYADD2;
                    l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD3          := tUHBankDetailsRec.INTERMEDIARYADD3;
                    l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYBICCODE       := tUHBankDetailsRec.INTERMEDIARYBICCODE;
                    l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYACCTNO        := tUHBankDetailsRec.INTERMEDIARYACCTNO;
                    l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYCODE          := tUHBankDetailsRec.INTERMEDIARYCODE;
                    l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYINFO          := tUHBankDetailsRec.INTERMEDIARYINFO;
                    l_utdtxn04.v_txnsettlementtbl(tCount).FURTHERCREDITNAME         := tUHBankDetailsRec.FURTHERCREDITNAME;
                    l_utdtxn04.v_txnsettlementtbl(tCount).FURTHERCREDITACCTNO       := tUHBankDetailsRec.FURTHERCREDITACCTNO;
                    l_utdtxn04.v_txnsettlementtbl(tCount).REFERENCE1                := tUHBankDetailsRec.REFERENCE1;
                    l_utdtxn04.v_txnsettlementtbl(tCount).REFERENCE2                := tUHBankDetailsRec.REFERENCE2;
                END IF;

                l_utdtxn04.v_txnsettlementtbl(tCount).CheckStatus             := 'N';
                dbg('---------------12---------------');
                pkgCommitFlag                               := 'Y';
                pkgTransactionDAL.spGetTxnProcessingInfo(l_utdtxn04.v_consolidatedtxntbl.FundID,
                l_utdtxn04.v_consolidatedtxntbl.TransactionType,
                l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
                opTxnProcessingRules,
														PkgError
														);
                IF l_utdtxn04.v_consolidatedtxntbl.PaymentMode = 'T' THEN
                    IF pkgTransactionBll.sfApplicableAccTypeChk(opTxnProcessingRules.ApplicableAccountTypes, l_utdtxn04.v_txnsettlementtbl) = FALSE THEN
                        opErrorCode   := 'E-ACCTYPEALLOW';
                        opErrorNumber := 30054;
                        opErrorMsg    := 'Unit Holder''s Bank Account Type is not applicable for the Fund and Transaction type.';
                        pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); 
                        RAISE BODExcep;
                    END IF;
                END IF;

                l_utdtxn04.v_consolidatedtxntbl.LOCKINPERIODFORGAIN := NULL;
                IF l_utdtxn04.v_consolidatedtxntbl.TransactionType = '02' THEN
                    pkgTransactionDAL.spGetGeneralOperatingRulesInfo(l_utdtxn04.v_consolidatedtxntbl.FundID,
                    l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
                    opGenOprRulesRec,
                    pkgError);
                    IF opGenOprRulesRec.AgeingBasedOn = 'I' THEN
                        l_utdtxn04.v_consolidatedtxntbl.LOCKINPERIODFORGAIN := opGenOprRulesRec.DefaultLockInPeriodForGain;
                    END IF;
                END IF;

                pkgTransactionBll.pkgTxnAddInfo.ScripBased := 0;

                FOR eachTxnDetails IN cur_TxnDetails(EachRec.TransactionNumber)
                LOOP
                    dbg('eachTxnDetails.RetainAgeing' || to_char(eachTxnDetails.RetainAgeing));
                    l_utdtxn04.v_txndetailstbl := eachTxnDetails;
                END LOOP;
                dbg('B4 GO Check ipGOOrNot ' || ipGOOrNot);
                IF NVL(ipGOOrNot, -1) = -1 THEN
                    dbg('sal came here 1');
                    dbg('Checking stop code validation here');
                    dbg('l_utdtxn04.v_consolidatedtxntbl.UnitHolderID..'||l_utdtxn04.v_consolidatedtxntbl.UnitHolderID);
                    dbg('l_utdtxn04.v_consolidatedtxntbl.FundId..'||l_utdtxn04.v_consolidatedtxntbl.FundId);
                    dbg('l_utdtxn04.v_consolidatedtxntbl.Transactiondate..'||l_utdtxn04.v_consolidatedtxntbl.Transactiondate);
                    dbg('l_utdtxn04.v_consolidatedtxntbl.TransactionType..'||l_utdtxn04.v_consolidatedtxntbl.TransactionType);
                    dbg('l_utdtxn04.v_consolidatedtxntbl.RefType..'||l_utdtxn04.v_consolidatedtxntbl.RefType);
                    dbg('l_utdtxn04.v_consolidatedtxntbl.Communicationmode..'||l_utdtxn04.v_consolidatedtxntbl.Communicationmode);

					--FDD_FCIS_12.4.0.0.0$HSBCHK_R9_Status Codes_V1 :: SAGAR :: 10-JAN-2019
					-- Added pkgValidateUHStopAcc_Custom pkg as moving standalone sfValidateUHStopAccount_Custom to pkg :: SAGAR :: 10-JAN-2019
                    --IF NOT sfValidateUHStopAccount_Custom(ipUnitholderID   => l_utdtxn04.v_consolidatedtxntbl.UnitHolderID
					IF NOT pkgValidateUHStopAcc_Custom.sfValidateUHStopAccount_Custom(ipUnitholderID   => l_utdtxn04.v_consolidatedtxntbl.UnitHolderID
                                                         ,ipFundId         => l_utdtxn04.v_consolidatedtxntbl.FundId
                                                         ,ipTxnDate        => l_utdtxn04.v_consolidatedtxntbl.Transactiondate
                                                         ,ipCalledFrom     => 'TXN'
                                                         ,opErrorCode      => tErrorCode
                                                         ,opErrorDesc      => tErrorDesc
                                                         ,opRestriction    => opRestriction
                                                         ,ipTransactionType=> l_utdtxn04.v_consolidatedtxntbl.TransactionType
                                                         ,ipRefType        => l_utdtxn04.v_consolidatedtxntbl.RefType
                                                         ,ipComMode        => l_utdtxn04.v_consolidatedtxntbl.Communicationmode
														 ,referenceNumber  => l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber  --FCIS_12.1.0.0.0$0$HSBCHK_R9 :: IUT :: #109 :: Chandra :: 12-Feb-19 :: changes
                                                        )
                    THEN
                    Dbg('Failed in pkgValidateUHStopAcc_Custom.sfValidateUHStopAccount_Custom when called from Pkgtxnbll_custom for transactionnumber= '||Pkgtransactionbll.Pkgtxn.v_consolidatedtxntbl.transactionnumber);
                ELSE
                    Dbg('opRestriction--->'||opRestriction);
                    IF opRestriction = '1' THEN
                        -- Error...
                        pkgError.ErrorCode      := tErrorCode;
                        pkgError.Description    := tErrorDesc;
                        pkgError.ErrorNumber    := 20348 ;
                        pkgError.ProcedureName  := 'spValidateTransaction';
                        SPSTRINGDELIMITER(tErrorDesc, '~', tTbl, tCountSplit);
                        IF tCountSplit > 0 THEN
                            FOR I IN tTbl.FIRST .. tTbl.LAST
                            LOOP
                                pr_log_error(g_function_id,g_Source,tErrorCode,tTbl(I));
                            END LOOP;
                            RAISE BODExcep;
                        END IF;
                    END IF;
                END IF;
                Dbg ('sal came here 2');
				--FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes starts
				--below variables are assigned in pkguploadtransaction once the transaction is created,just before auth
				--hence,they have to be reset before creation of second transaction
				--otherwise pkgtransactionbll.pkgtpr will not be populated for the new txn(during auth operation)
				PKGTRANSACTIONBLL.PKGFUNDID:=NULL;
				PKGTRANSACTIONBLL.PKGTXNDATE:=NULL;
				PKGTRANSACTIONBLL.PKGTOFUNDID:=NULL;
				PKGTRANSACTIONBLL.PKGTXNCURRENCY:=NULL;
				PKGTRANSACTIONBLL.PKGTXNTYPE:=NULL;
				--FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes ends
                pkgtransaction.pkgcommitflag                           := 'Y';
                PKGTRANSACTIONBLL.PKGTXNADDINFO.AUTOAUTH               := NULL;
                pkgTransactionBll.pkgTxnAddInfo.AutoAuthFnCode         := NULL;
                pkgTransactionBll.pkgTxnAddInfo.adjustmenttxn          := 'N';
				--SHAZIA :: TAO :: BSTA-7533 :: Only one switch out transaction would be created if there is not sufficient unit balance  :: 03-April-2024 :: START
                --pkgTransactionBll.pkgTxnAddInfo.CalledFrom             := 'S';
				pkgTransactionBll.pkgTxnAddInfo.CalledFrom             := 'B';
				--SHAZIA :: TAO :: BSTA-7533 :: Only one switch out transaction would be created if there is not sufficient unit balance  :: 03-April-2024 :: END
                pkgTransactionBll.pkgTxnAddInfo.confirmtransaction     := TRUE;
                pkgTransactionBll.pkgTxnAddInfo.DoNonTaxLimitCheck     := FALSE;
                pkgTransactionBll.pkgTxnAddInfo.TxnMode                := 1; 
                dbg('Before calling PkgTxnBll_Custom.spSetTxnCustomData to insert in custom layer');
                pkgTxnBll_Custom.spSetTxnCustomData(l_utdtxn04_Custom);
                pkgTxnBll_Custom.pkgPSCalledFrom  := 'NONNOTIONALPSEUDO'; 
                dbg('Test fundid ************ ' || l_utdtxn04.v_consolidatedtxntbl.fundid);
                dbg('Test subscriptionfundid* ' || l_utdtxn04.v_consolidatedtxntbl.subscriptionfundid);
                dbg('Test paymentstatus     * ' || l_utdtxn04.v_consolidatedtxntbl.paymentstatus);
                dbg('Test PAYMENTALLOWED    * ' || l_utdtxn04.v_consolidatedtxntbl.PAYMENTALLOWED);
		--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START	 
				dbg('Test TransactionDate    * ' || l_utdtxn04.v_consolidatedtxntbl.TransactionDate);
				dbg('Test PaymentMode    * ' || l_utdtxn04.v_consolidatedtxntbl.PaymentMode);
		--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
                IF NOT pkgTransaction.fn_gen_transaction(l_utdtxn04, opErrorCode, opErrorMsg) THEN
                    Dbg ('Error Code Is :' || opErrorCode);
                    Dbg ('Error Msg Is  :' || opErrorMsg);
                    RAISE BODExcep;
                END IF;
                Dbg ('Inserted the same in the Custom layer also ' || l_utdtxn04_Custom.v_constxncustom.TransactionNumber);
                Dbg ('~~~~~Output txn no. after PS ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber);
                Dbg ('l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber ' || l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber);
                PKGCOUNT := PKGCOUNT + 1;
                DBG('PkgCount is : ' || PkgCOUNT);
                DBG('PkgCommitCounter is : ' || PkgCommitCounter);
				--FCIS_12.4.0.0.0$HSBCHK_R5  :: Thulasiram.s :: Upload changes :: 20-mar-2018 :: Start
                /* IF PKGCOUNT >= PKGCOMMITCOUNTER THEN
                    TBLRESULT := PKGBULKAUTHORIZE.SFINSERTTRANSACTIONDATA;
                    DBG('PkgCount is greater than PkgCommitCounter...');
                    PKGCOUNT := 0;
                    IF NVL(PKGTRANSACTION.PKGCOMMITFLAG,'Y') = 'Y' THEN
                        IF NOT TBLRESULT THEN
                            DBG('Going to Rollback');
                            ROLLBACK;
                        ELSE
                            DBG('committing');
                        END IF;
                    END IF;
                END IF; */
				--FCIS_12.4.0.0.0$HSBCHK_R5  :: Thulasiram.s :: Upload changes :: 20-mar-2018 :: End

                ELSE
                    dbg('sal came here 3');
                    dbg('ipTransactionNumber ' || ipTxnNum);
					--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
                    --tTxnNumber := 'PS' || SUBSTR(ipTxnNum, 3);
					IF (l_utdtxn04.v_consolidatedtxntbl.TransactionType <>'04') THEN
						tTxnNumber := 'PS' || SUBSTR(ipTxnNum, 3);
					ELSE
						tTxnNumber := ipTxnNum;
					END IF;	
					--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
					
                    dbg('tTxnNumber ' || tTxnNumber);
                    dbg('SAL in spFmgGenPseudoSwitch_h_Custom while inserting in ConsolidatedTxnTempTbl');
                    DELETE FROM ConsolidatedTxnTempTbl WHERE KeyString = tTxnNumber;
                    INSERT INTO ConsolidatedTxnTempTbl
                                (
                                KeyString,
                                AcknowledgementPrinted,
                                ConfirmationPrinted,
                                SentToRegistrar,
                                AllotedFlag,
                                CommunicationMode,
                                PolicyNumber,
                                ProductID,
                                CIFNumber,
                                UnitTrackingIndicator,
                                DeliveryOption,
                                TransactionDate,
                                FundID,
                                ReferenceNumber,
                                TransactionType,
                                TransactionMode,
                                RefType,
                                TransactionCurrency,
                                TransactionCurrencyAmount, 
                                AmountApplied,
                                UnitsApplied,
                                FromPriceDate,
                                ToFundID,
                                ToPriceDate,
                                DateAlloted,
                                UnitHolderID,
                                ToUnitholderID,
                                OldTransactionNumber,
                                AgentCode,
                                BranchCode,
                                ModuleID,
                                Mod_No,
                                Maker_ID,
                                Maker_Dt_Stamp,
                                Checker_ID,
                                Checker_Dt_Stamp,
                                FromFundPriceBasis,
                                ToFundPriceBasis,
                                SettlementDate,
                                PaymentMode,
                                SubPaymentMode,
                                GrossOrNet,
                                ClearingDate,
                                PriceCurrency
                                )
                        VALUES
                                (
                                tTxnNumber,
                                -1, --AcknowledgementPrinted  ,
                                -1, --ConfirmationPrinted   ,
                                -1, --SentToRegistrar     ,
                                'N', --AllotedFlag       ,
                                l_utdtxn04.v_consolidatedtxntbl.CommunicationMode,
                                'UT', --PolicyNumber       ,
                                'UT', --ProductID          ,
                                l_utdtxn04.v_consolidatedtxntbl.CIFNumber, --CIFNumber        ,
                                -1, --UnitTrackingIndicator   ,
                                'R', --DeliveryOption      ,
                                l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
                                l_utdtxn04.v_consolidatedtxntbl.FundID,
                                l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber,
                                l_utdtxn04.v_consolidatedtxntbl.TransactionType,
                                l_utdtxn04.v_consolidatedtxntbl.TransactionMode,
                                l_utdtxn04.v_consolidatedtxntbl.RefType,
                                l_utdtxn04.v_consolidatedtxntbl.TransactionCurrency,
                                l_utdtxn04.v_consolidatedtxntbl.AmountApplied, 
                                l_utdtxn04.v_consolidatedtxntbl.AmountApplied,
                                NULL,
                                l_utdtxn04.v_consolidatedtxntbl.FromPriceDate,
								--MEGHA :: TAO :: Parking money :: 13-08-2024 :: START
								--NULL
                                decode(l_utdtxn04.v_consolidatedtxntbl.TransactionType,'04',l_utdtxn04.v_consolidatedtxntbl.ToFundID,NULL),
								--MEGHA :: TAO :: Parking money :: 13-08-2024 :: END
                                NULL,
                                NULL,
                                l_utdtxn04.v_consolidatedtxntbl.UnitHolderID,
                                l_utdtxn04.v_consolidatedtxntbl.ToUnitholderID,
                                NULL,
                                l_utdtxn04.v_consolidatedtxntbl.AgentCode,
                                l_utdtxn04.v_consolidatedtxntbl.BranchCode,
                                l_utdtxn04.v_consolidatedtxntbl.ModuleID,
                                1,
                                l_utdtxn04.v_consolidatedtxntbl.Maker_ID,
                                l_utdtxn04.v_consolidatedtxntbl.Maker_Dt_Stamp,
                                'SYSTEM',
                                l_utdtxn04.v_consolidatedtxntbl.Checker_Dt_Stamp,
                                l_utdtxn04.v_consolidatedtxntbl.FromFundPriceBasis,
                                NULL,
                                l_utdtxn04.v_consolidatedtxntbl.SettlementDate,
                                l_utdtxn04.v_consolidatedtxntbl.PaymentMode,
                                l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode,
                                l_utdtxn04.v_consolidatedtxntbl.GrossOrNet,
                                NULL,
                                l_utdtxn04.v_consolidatedtxntbl.PriceCurrency
                                );

                    dbg('sal came here 4');
                    dbg('SQL%ROWCOUNT' || SQL%ROWCOUNT);
                    DELETE FROM TxnIntermediaryTempTbl WHERE KeyString = tTxnNumber;
                    FOR i IN l_utdtxn04.v_txnintermediarytbl.FIRST .. l_utdtxn04.v_txnintermediarytbl.LAST
                    LOOP
                        INSERT INTO TxnIntermediaryTempTbl
                                    (KEYSTRING,
                                    EntityID,
                                    EntityType,
                                    SPLITPERCENTAGE,
                                    FROMORTOLEG)
                              VALUES
                                    (tTxnNumber,
                                    l_utdtxn04.v_txnintermediarytbl(i).EntityID,
                                    l_utdtxn04.v_txnintermediarytbl(i).EntityType,
                                    l_utdtxn04.v_txnintermediarytbl(i).SplitPercentage,
                                    l_utdtxn04.v_txnintermediarytbl(i).FromOrToLeg);
                                    dbg('TXN INTERMEDIARY SQL%ROWCOUNT' || SQL%ROWCOUNT);
                    END LOOP;
                    dbg('sal came here 5');

                    INSERT INTO OverrideReturnValuesTempTbl
                                (KeyString,
                                TransactionDate,
                                FundID,
                                UnitHolderID,
                                LOADID,
                                SLABSEQNO,
                                SLABFROMDATE,
                                SLABTODATE,
                                SLABFROMAMOUNT,
                                SLABTOAMOUNT,
                                SLABFROMUNITS,
                                SLABTOUNITS,
                                SLABFROMDAYS,
                                SLABTODAYS,
                                FLOORVALUE,
                                CEILINGVALUE,
                                ORIGINALRETURNVALUE,
                                OVERRIDENRETURNVALUE,
                                CHANGETYPE,
                                CHANGEVALUE,
                                GROUPID)
                        SELECT 
                                tTxnNumber, --GO Txn Number
                                c.TransactionDate, --TransactionDate,
                                c.SubscriptionFundID,
                                c.UnitHolderID,
                                a.LOADID,
                                SLABSEQNO,
                                SLABFROMDATE,
                                SLABTODATE,
                                SLABFROMAMOUNT,
                                SLABTOAMOUNT,
                                SLABFROMUNITS,
                                SLABTOUNITS,
                                SLABFROMPERIOD, --SLABFROMDAYS,
                                SLABTOPERIOD, --SLABTODAYS,
                                FLOORVALUE,
                                CEILINGVALUE,
                                RETURNVALUE, --ORIGINALRETURNVALUE,
                                NVL(b.ChangeValue, ReturnValue), --OVERRIDENRETURNVALUE,
                                b.CHANGETYPE,
                                b.ChangeValue, --CHANGEVALUE,
                                b.GROUPID
                        FROM LoadDetailsTbl a,
                            GOLoadDetailsTbl_Custom B,
                            GOTxnMasterTbl_Custom   C
                        WHERE b.GoMasterTxnNo = tTxnNumber
                            AND c.TransactionNumber = tTxnNumber
                            AND b.FundID = c.SubscriptionFundID
                            AND a.LoadID = b.LoadID;
                    END IF; 
                dbg('~~~~~Output txn after Creating Switch ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber);
            END IF; 
        EXCEPTION
            WHEN BODExcep THEN
                ROLLBACK TO NoUpdate;
                dbg('sal came here 6');
                dbg(' COMING HERE in BODEXCEP ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber || opErrorCode);
                spInsertEodErrorLogTbl(EachRec.TransactionNumber,
                'Psuedo Switch',
                opErrorCode,
                opErrorNumber,
                opErrorMsg,
                ipAppDate,
                sfGetLocalTime(ipModuleID),
                'spFmgGenSwiOldNewMny_h_Custom');
                tTxnInErrorCounter := tTxnInErrorCounter + 1;
            WHEN OTHERS THEN
                dbg('sal came here 66');
                dbg(' COMING HERE in Others ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber || opErrorCode);
                ROLLBACK TO NoUpdate;
                spInsertEodErrorLogTbl(EachRec.TransactionNumber,
                'Psuedo Switch',
                opErrorCode,
                opErrorNumber,
                opErrorMsg,
                ipAppDate,
                sfGetLocalTime(ipModuleID),
                'spFmgGenSwiOldNewMny_h_Custom');
                tTxnInErrorCounter := tTxnInErrorCounter + 1;
        END;
    END LOOP;
    dbg('sal came here 7');
    dbg('Going to call Pkgbulkauthorize.sfInsertTransactionData outside the loop...');
    tBlResult := pkgbulkauthorize.sfInsertTransactionData;
    IF NVL(pkgTransaction.pkgCommitFlag,'Y') = 'Y' THEN
    IF NOT tBlResult THEN
    ROLLBACK;
    END IF;
    END IF;
    spInsertResultTbl('I-SUCCESS',NULL,'PseudoSwitch Generation Completed With Errors FOR:' || tTxnInErrorCounter || 'Txn(s)','spFmgGenSwiOldNewMny_h_Custom',ipKeyString,20056);
    dbg('sal came here 8');
    dbg('after spFmgGenSwiOldNewMny_h_Custom');
    dbg('Exit spFmgGenSwiOldNewMny_h_Custom');
EXCEPTION
    WHEN RetNext THEN
        dbg(' COMING HERE in RetNext (2) ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber || opErrorCode);
        ROLLBACK;
        spInsertResultTbl(opErrorCode, opErrorTable, opErrorMsg, 'spFmgGenSwiOldNewMny_h_Custom', ipKeyString, opErrorNumber, NULL);
        dbg('RetNext');
  WHEN OTHERS THEN
        dbg(' COMING HERE in last ecxeption ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber || opErrorCode);
        ROLLBACK;
        dbg('ERROR');
        dbg('Error is occured during processing');
        dbg('Error Message is :' || SQLERRM);
        opErrorCode   := 'E-SQLERR';
        opErrorTable  := NULL;
        opErrorMsg    := SUBSTR(SQLERRM, 1, 255);
        opErrorNumber := 20054;
        spInsertResultTbl(opErrorCode, opErrorTable, opErrorMsg, 'spFmgGenSwiOldNewMny_h_Custom', ipKeyString, opErrorNumber, NULL);
END spFmgGenSwioldnewmny_h_Custom;
/
show err