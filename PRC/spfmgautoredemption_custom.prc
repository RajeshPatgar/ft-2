CREATE OR REPLACE PROCEDURE spFMGAutoRedemption_Custom
(
 ipAppDate			IN		DATE,
 ipKeyString		IN 		spResultTbl.KeyString%TYPE := NULL,
 ipProcessNumber	IN		AutoRedHDRTbl_Custom.ProcessNumber%TYPE,
 ipCommit   		IN		VARCHAR2 := 'Y'
)
/*------------------------------------------------------------------------------------------
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright © 2018  Oracle and/or its affiliates.  All rights reserved.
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
** Written By			: Tanu Shree Jain
** Date of Creation    	: 13-Feb-2018
** Release				: FDD_FCIS_12.4.0.0.0$HSBCHK_R6
** Module				: UT - FMG
** Purpose				: This proc will be used to generate Redemption Transaction when
**						  certain conditions are met (Auto Redemption - 03 Txn)
**						  This proc will be invoked from utpks_UtdAuRed_Custom, batch screen
** Criteria				:
						  -- A. Excempt Auto Redemption UnitHolder will be excluded for 03 txn gen
						  -- B. needs to verify/check  below condition
							    -------------------------------------
						  -- UnitBalance <= Min Holding at Entity level (AMCID of the UH)
						  --- i) Min Holding.. always will be maintained in Amount, Whereas UnitBalance in Units
						  ---    So, required units into Amount converion..
						  ---  Amt := Unit Balance * Fund Price (NAV)
						  -- TotalUnitBalance = UnitBalance + Blocked Units + Provisional Units + Unalloted Units
						  -- C. unallotted transaction units will also be added into UnitBalance
						  -- D. unallotted Amount based transaction will also be added into UnitBalance
						  -- E. FX will be handeld where Txn Ccy <> FBC
**						  -- F.	Redeemable units calc
**								---------------------
**						  -- i) system will take only UnitBalance and do Minus Unallotted Outflow Units
**						  -- ii) system may add Provisional units into the redeemable units only
**						         fund level LinkToUnsettledInflows is set to TRUE
**						  -- G. RedeemableUnits =  UnitBalance - Unallotted Outflow Units +	
**						     Provisional units if LinkToUnsettledInflows is true
**	
** Caller				: utpks_UtdAuRed_Custom
** Tables accessed		: AutoRedDtlTbl_Custom, AutoRedHDRTbl_Custom, UnitHolderFundTbl, 
**                        ConsolidatedTxnTbl, FundPriceHDRTbl, FundDemographicsTbl,
**                        TxnProcessingRulesTbl
** Log Tbl 				: AutoRedemptionLogTbl_Custom
**
*/
AS
	tUHBankDetailsRec		    	UHBankDetailsTbl%ROWTYPE;
	l_Utdtxn01			        	pkgTransactionBll.TY_TXNTYPE;
	tFBC					    	FundDemographicsTbl.FundBaseCurrency%TYPE;
	tErrorCode           	    	spResultTbl.ErrorCode%TYPE;
	tErrorMsg            	    	spResultTbl.Description%TYPE;
	tBrokerCount       		    	PLS_INTEGER := 1;
	tCommitCounter     		    	DefaultsTbl.CommitCounter%TYPE;
	tTxnCounter		            	PLS_INTEGER := 0;
	tBlnResult                  	BOOLEAN;
	FetchNext				    	EXCEPTION;
	tAMCID                      	FundDemographicsTbl.AMCID%TYPE;
	tSourceID        		    	SourceTbl.SourceID%TYPE;
	tGORSourceID					SourceTbl.SourceID%TYPE;
	tAccrualAmt                 	ConsolidatedTxnTbl.AmountApplied%TYPE;
	tAMCMinHoldingAmt               AutoRedHDRTbl_Custom.MinHoldingAmount%TYPE;
	tMinHoldingCurrency             AutoRedHDRTbl_Custom.MinHoldingCurrency%TYPE; 
	tNAV                  			FundPriceHdrTbl.DeclaredNAV%TYPE;
	tKeyString                    	spResultTbl.KeyString%TYPE;
	tRuleEffectiveDate              FundDemoGraphicsTbl.RuleEffectiveDate%TYPE;
	tNoOfDecimalsForUnits           SharesCharacteristicsTbl.NoOfDecimalsForUnits%TYPE;
	tRoundOffTruncate               SharesCharacteristicsTbl.RoundOffTruncate%TYPE;
	tLinkToUnsettledInflows         TxnProcessingRulesTbl.LinkToUnsettledInflows%TYPE; 
	tTotalUnitBalance               UnitholderFundtbl.UnitBalance%TYPE; 
	tUnitsApplied                   ConsolidatedTxnTbl.UnitsApplied%TYPE;
	tSumUnAllottedInflowUnits_U     ConsolidatedTxnTbl.UnitsApplied%TYPE;
	--Chandrakanth@UAT/1188 Changes 20-AUG-20 Starts
	tSumUnAllottedInflowUnits_A		ConsolidatedTxnTbl.UnitsApplied%TYPE;
	--Chandrakanth@UAT/1188 Changes 20-AUG-20 ends
	tSumUnAllottedOutflowUnits_U    ConsolidatedTxnTbl.UnitsApplied%TYPE;
	tSumUnAllottedInflowAmount	    ConsolidatedTxnTbl.AmountApplied%TYPE;
	tSumUnAllottedOutflowAmount	    ConsolidatedTxnTbl.AmountApplied%TYPE;
	tSumUnAllottedOutflowUnits_A    ConsolidatedTxnTbl.UnitsApplied%TYPE;
	tTotUnAllottedInflowUnits       ConsolidatedTxnTbl.UnitsApplied%TYPE;
	tTotUnAllottedOutflowUnits      ConsolidatedTxnTbl.UnitsApplied%TYPE;
	tTotUnallottedInflowAmount      ConsolidatedTxnTbl.AmountApplied%TYPE;
	tTotUnallottedOutflowAmount     ConsolidatedTxnTbl.AmountApplied%TYPE;
	tAmountApplied                  ConsolidatedTxnTbl.AmountApplied%TYPE; 
	--Harish@UAT/1188 Changes 20-AUG-20 Starts
	--tExchangerate               	ExchangeRateTbl.BuyRate%TYPE;
	--Harish@UAT/1188 Changes 20-AUG-20 Ends
	tEuroEquivalent                 ReinvestmentDetailsTbl.ReinvestmentEuroForFromFund%TYPE;
	tRateType                       VARCHAR2 (1);
	tBuySRCSerialNo                 ExchangeRateTbl.SerialNumber%TYPE;
	tSellSrcSerialNo                ExchangeRateTbl.SerialNumber%TYPE;
	tDerivedSRCSerialNo             ExchangeRateTbl.SerialNumber%TYPE;                                
	tErrorNumber     	            spResultTbl.ErrorNumber%TYPE;
	tErrorProc       	            spResultTbl.ProcedureName%TYPE;
	tNumExchangeRate 	            ExchangeRateTbl.BuyRate%TYPE;
	I								PLS_INTEGER;
	TYPE ty_AutoRedLogArrayTbl 		IS TABLE OF AutoRedemptionLogTbl_Custom%ROWTYPE INDEX BY BINARY_INTEGER;
	tAutoRedLogArrayTbl 			ty_AutoRedLogArrayTbl;
	TYPE ty_SourceIDTbl				IS TABLE OF DefaultsTbl.DefaultSourceID%TYPE INDEX BY DefaultsTbl.FPKey%TYPE;
	tSourceIDTbl					ty_SourceIDTbl;
	
	CURSOR c_FetchUnitHolder (ipFundID FundDemographicsTbl.FundID%TYPE)
	IS
		SELECT 	UnitHolderID, FundID, UnitBalance, ProvisionalUnits, BlockedUnits, PolicyNumber, ProductID
		FROM	UnitHolderFundTbl a
		WHERE 	FundID 		= ipFundID
        AND 	(UnitBalance > 0 OR ProvisionalUnits > 0)
		AND		NOT	EXISTS (   
							SELECT 	1
							FROM 	UnitHolderTbl_Custom
							WHERE 	UnitHolderID		= a.UnitHolderID
							AND		ExemptFromAutoRed 	= 'Y'
						   );
							
	CURSOR c_UHIntermediary (cpUHID UnitHolderTbl.UnitHolderID%TYPE)
	IS
		SELECT 	*
		FROM 	UHIntermediaryTbl
		WHERE 	UnitHolderID		 = cpUHID
		AND		DefaultIntermediary <> 0;

	CURSOR c_AutoRedFund
	IS
		SELECT	FundID
		FROM 	AutoRedDtlTbl_Custom
		WHERE	ProcessNumber = ipProcessNumber;
		
	CURSOR c_DefaultSourceID
	IS
		SELECT 	DefaultSourceID, FPKey
		FROM 	DefaultsTbl;
		
	PROCEDURE Dbg (p_msg VARCHAR2)
	IS
		l_msg 	VARCHAR2 (32767);
	BEGIN
		l_msg := 'spFMGAutoRedemption_Custom ==>' || p_msg;
		Debug.PR_Debug ('UT' ,l_Msg);
	END Dbg;
	
	PROCEDURE spInsertCustomLog 
	IS
	BEGIN
		Dbg('Inserting Log data');
		IF tAutoRedLogArrayTbl.COUNT > 0 THEN 
			FORALL I IN tAutoRedLogArrayTbl.FIRST..tAutoRedLogArrayTbl.LAST 
				INSERT INTO AutoRedemptionLogTbl_Custom VALUES tAutoRedLogArrayTbl(I); 
		END IF;
		tAutoRedLogArrayTbl.DELETE;
	END;

BEGIN
    tKeyString  := ipKeyString;
	Dbg ('inside spFMGAutoRedemption_Custom');
	SELECT 	CommitCounter
	INTO 	tCommitCounter
	FROM 	DefaultsTbl
	WHERE 	FPKey = pkgGlobal.ModuleID;
	
	-----------------------------------------------
	-- TEMP INSERT, it is a global temp tbl
	-- fetching all unalloted txn details in order to sum the units
	INSERT	INTO ConsTxnGTempTbl_Custom
	SELECT  UnitHolderID, FundID, TransactionType, AmountApplied, UnitsApplied, 
			ToUnitHolderID, ToFundID, TransactionCurrencyAmount, SourceID,TransactionCurrency,TransactionMode,TransactionDate
	FROM    ConsolidatedTxnTbl
	WHERE  	AllotedFlag 			= 'N'
	AND		Once_Auth				= 'Y'
	AND		OldTransactionNumber	IS NULL;
	-----------------------------------------------

	-- actual code starts from here	
	BEGIN
		SELECT 	MinHoldingAmount, MinHoldingCurrency
		INTO 	tAMCMinHoldingAmt, tMinHoldingCurrency
		FROM 	AutoRedHDRTbl_Custom
		WHERE 	ProcessNumber = ipProcessNumber;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			Dbg ('no record to process, so exiting');
			RETURN;
	END;
	FOR EachRec IN c_DefaultSourceID
	LOOP
		tSourceIDTbl (EachRec.FPKey) := EachRec.DefaultSourceID;
	END LOOP;

	FOR EachFund IN c_AutoRedFund
	LOOP
		Dbg ('EachFund.FundID : ' || EachFund.FundID);
		tSourceID := NULL;
		BEGIN
			SELECT	FundBaseCurrency, AMCID, RuleEffectiveDate
			INTO	tFBC, tAMCID, tRuleEffectiveDate
			FROM	FundDemoGraphicsTbl
			WHERE	FundID 			= EachFund.FundID
			AND 	LatestRule		<> 0
			AND		FundEnabled 	<> 0;
			
			SELECT	NoOfDecimalsForUnits, RoundOffTruncate
			INTO	tNoOfDecimalsForUnits, tRoundOffTruncate
			FROM 	SharesCharacteristicsTbl
			WHERE	FundID 				= EachFund.FundID
			AND		RuleEffectiveDate	= tRuleEffectiveDate;

			SELECT	LinkToUnsettledInflows
			INTO	tLinkToUnsettledInflows
			FROM 	TxnProcessingRulesTbl
			WHERE	FundID 				= EachFund.FundID
			AND		RuleEffectiveDate	= tRuleEffectiveDate
			AND 	TransactionType 	= '03';
			
			-- SourceID frm GOR
			SELECT	ExchangeRateSource
			INTO	tGORSourceID
			FROM 	GeneralOperatingRulesTbl
			WHERE	FundID 				= EachFund.FundID
			AND		RuleEffectiveDate	= tRuleEffectiveDate;
			IF tGORSourceID IS NOT NULL THEN
				tSourceID := tGORSourceID;
			END IF;

			SELECT  DeclaredNAV 
			INTO 	tNAV
			FROM    FundPriceHDRTbl
			WHERE   FundID 		= EachFund.FundID
			AND 	LatestPrice	<> 0;
			Dbg ('tNAV : ' || tNAV);
			Dbg ('tFBC : ' || tFBC);
			Dbg ('tAMCMinHoldingAmt : ' || tAMCMinHoldingAmt);
			Dbg ('tMinHoldingCurrency : ' || tMinHoldingCurrency);
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				Dbg ('No data found, so exiting');
				RETURN;
		END;

		FOR EachRec IN c_FetchUnitHolder (EachFund.FundID)
		LOOP
			SAVEPOINT TxnSave;
			BEGIN
				Dbg('EachRec.UnitHolderID : ' || EachRec.UnitHolderID);
				l_Utdtxn01 := NULL;
				l_Utdtxn01.v_vw_TxnIntermediaryTbl.DELETE;
				l_Utdtxn01.v_TxnSettlementTbl.DELETE;
				
				tSumUnAllottedInflowUnits_U 	:= 0;
				tSumUnAllottedOutflowUnits_U	:= 0;
				tSumUnAllottedOutflowUnits_A	:= 0;
				tSumUnAllottedInflowAmount		:= 0;
				tSumUnAllottedOutflowAmount		:= 0;
				--Chandrakanth@UAT/1188 Changes 20-AUG-20 Starts
				tSumUnAllottedInflowUnits_A		:= 0;
				--Chandrakanth@UAT/1188 Changes 20-AUG-20 Ends
				------------------------------------
				-- From Fund and UnitsApplied <> 0
				------------------------------------
				-- 1A. to take unallotted INFLOW transaction units for From UnitHolderID -- 02
				SELECT  SUM (UnitsApplied)
				INTO  	tTotUnAllottedInflowUnits
				FROM    ConsTxnGTempTbl_Custom
				WHERE   UnitHolderID 	= EachRec.UnitHolderID
				AND     FundID			= EachRec.FundID
				AND		UnitsApplied	> 0
				AND		TransactionType IN ('02','07');
				tSumUnAllottedInflowUnits_U := tSumUnAllottedInflowUnits_U + NVL (tTotUnAllottedInflowUnits,0);
				Dbg('1tTotUnAllottedInflowUnits-and-tSumUnAllottedInflowUnits_U=>' || tTotUnAllottedInflowUnits ||'-and-'||tSumUnAllottedInflowUnits_U);
				
				-- 2A. to take unallotted OUTFLOW transaction units for From UnitHolderID <> 02
				SELECT  SUM (UnitsApplied)
				INTO  	tTotUnAllottedOutflowUnits
				FROM    ConsTxnGTempTbl_Custom
				WHERE   UnitHolderID 	= EachRec.UnitHolderID
				AND     FundID			= EachRec.FundID
				AND		UnitsApplied	> 0
				AND		TransactionType NOT IN ('02','07');
				tSumUnAllottedOutflowUnits_U :=  tSumUnAllottedOutflowUnits_U + NVL (tTotUnAllottedOutflowUnits,0);
				Dbg('2tTotUnAllottedOutflowUnits-and-tSumUnAllottedOutflowUnits_U=>' || tTotUnAllottedOutflowUnits ||'-and-'||tSumUnAllottedOutflowUnits_U);
				
				-- 1B. to take unallotted INFLOW transaction units for To UnitHolderID -- 05
				SELECT  SUM (UnitsApplied)
				INTO  	tTotUnAllottedInflowUnits			
				FROM    ConsTxnGTempTbl_Custom
				WHERE   ToUnitHolderID	= EachRec.UnitHolderID
				AND     FundID			= EachRec.FundID
				AND		UnitsApplied 	> 0;
				tSumUnAllottedInflowUnits_U :=  tSumUnAllottedInflowUnits_U + NVL (tTotUnAllottedInflowUnits,0);
                Dbg('3tTotUnAllottedInflowUnits-and-tSumUnAllottedInflowUnits_U=>' || tTotUnAllottedInflowUnits ||'-and-'||tSumUnAllottedInflowUnits_U);
				
				------------------------------------
				-- To Fund and UnitsApplied <> 0
				------------------------------------
				-- 1C. to take unallotted INFLOW transaction units for From UnitHolderID -- 04
				SELECT  SUM (UnitsApplied)
				INTO  	tTotUnAllottedInflowUnits			
				FROM    ConsTxnGTempTbl_Custom
				WHERE   UnitHolderID 	= EachRec.UnitHolderID
				AND     ToFundID		= EachRec.FundID
				AND		UnitsApplied 	> 0;
				tSumUnAllottedInflowUnits_U :=  tSumUnAllottedInflowUnits_U + NVL (tTotUnAllottedInflowUnits,0);
				Dbg('4tTotUnAllottedInflowUnits-and-tSumUnAllottedInflowUnits_U=>' || tTotUnAllottedInflowUnits ||'-and-'||tSumUnAllottedInflowUnits_U);
				
				------------------------------------
				-- From Fund and AmountApplied <> 0
				------------------------------------
				-- 1E. to take unallotted INFLOW transaction units for From UnitHolderID -- 02
				SELECT  SUM (AmountApplied)
				INTO  	tTotUnallottedInflowAmount
				FROM    ConsTxnGTempTbl_Custom
				WHERE   UnitHolderID 	= EachRec.UnitHolderID
				AND     FundID			= EachRec.FundID
				AND		AmountApplied	> 0
				AND 	TransactionType IN ('02','07');
				tSumUnAllottedInflowAmount := tSumUnAllottedInflowAmount + NVL (tTotUnallottedInflowAmount,0);
				Dbg('5tTotUnallottedInflowAmount=>' || tTotUnallottedInflowAmount);
				IF tTotUnallottedInflowAmount > 0 THEN
					tTotUnAllottedInflowUnits 	:= tTotUnallottedInflowAmount / tNAV;
					spCmnRound 
					(
					 tTotUnAllottedInflowUnits,
					 tRoundOffTruncate, 
					 tNoOfDecimalsForUnits,
					 NULL,
					 tErrorCode,
					 tErrorMsg,
					 tErrorNumber,
					 tErrorProc,
					 tTotUnAllottedInflowUnits
					);	
					Dbg('6tTotUnAllottedInflowUnits-and=>' || tTotUnAllottedInflowUnits);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Starts
					tSumUnAllottedInflowUnits_A	 :=  tSumUnAllottedInflowUnits_A + NVL(tTotUnAllottedInflowUnits,0);	
					Dbg('6tTotUnAllottedInflowUnits-and-tSumUnAllottedInflowUnits_A=>' || tTotUnAllottedInflowUnits ||'-and-'||tSumUnAllottedInflowUnits_A);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Ends
				END IF;	
				-- 2E. to take unallotted OUTFLOW transaction units for From UnitHolderID <> 02
				SELECT  SUM (AmountApplied)
				INTO  	tTotUnallottedOutflowAmount
				FROM    ConsTxnGTempTbl_Custom
				WHERE   UnitHolderID 	= EachRec.UnitHolderID
				AND     FundID			= EachRec.FundID
				AND		AmountApplied	> 0
				AND 	TransactionType NOT IN ('02','07');
				tSumUnAllottedOutflowAmount := tSumUnAllottedOutflowAmount + NVL(tTotUnallottedOutflowAmount,0);
				Dbg('7tTotUnallottedOutflowAmount=>' || tTotUnallottedOutflowAmount );
				IF tTotUnallottedOutflowAmount > 0 THEN
					tTotUnAllottedOutflowUnits := tTotUnallottedOutflowAmount / tNAV;
					spCmnRound 
					(
					 tTotUnAllottedOutflowUnits,
					 tRoundOffTruncate, 
					 tNoOfDecimalsForUnits,
					 NULL,
					 tErrorCode,
					 tErrorMsg,
					 tErrorNumber,
					 tErrorProc,
					 tTotUnAllottedOutflowUnits
					 );
					tSumUnAllottedOutflowUnits_A :=  tSumUnAllottedOutflowUnits_A + NVL(tTotUnAllottedOutflowUnits,0);
					Dbg('8tTotUnAllottedOutflowUnits-and-tSumUnAllottedOutflowUnits_A=>' || tTotUnAllottedOutflowUnits ||'-and-'||tSumUnAllottedOutflowUnits_A);
				END IF;
				-- 1F. to take unallotted INFLOW transaction units for To UnitHolderID -- 05
				SELECT  SUM (AmountApplied)
				INTO  	tTotUnallottedInflowAmount			
				FROM    ConsTxnGTempTbl_Custom
				WHERE   ToUnitHolderID 	= EachRec.UnitHolderID
				AND     FundID			= EachRec.FundID
				AND		AmountApplied	> 0;			
				tSumUnAllottedInflowAmount := tSumUnAllottedInflowAmount + NVL(tTotUnallottedInflowAmount,0);
				Dbg('9tTotUnallottedInflowAmount=>' || tTotUnallottedInflowAmount);
				IF tTotUnallottedInflowAmount > 0 THEN
					tTotUnAllottedInflowUnits 	:= tTotUnallottedInflowAmount / tNAV;
					spCmnRound 
					(
					 tTotUnAllottedInflowUnits,
					 tRoundOffTruncate, 
					 tNoOfDecimalsForUnits,
					 NULL,
					 tErrorCode,
					 tErrorMsg,
					 tErrorNumber,
					 tErrorProc,
					 tTotUnAllottedInflowUnits
					);
					Dbg('10tTotUnAllottedInflowUnits-and=>' || tTotUnAllottedInflowUnits);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Starts
					tSumUnAllottedInflowUnits_A	 :=  tSumUnAllottedInflowUnits_A + NVL(tTotUnAllottedInflowUnits,0);	
					Dbg('10tTotUnAllottedInflowUnits-and-tSumUnAllottedInflowUnits_A=>' || tTotUnAllottedInflowUnits ||'-and-'||tSumUnAllottedInflowUnits_A);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Ends
				END IF;
				------------------------------------
				-- To Fund and AmountApplied <> 0
				------------------------------------
				-- G. to take unallotted INFLOW transaction units for From UnitHolderID -- 04
				SELECT  SUM (AmountApplied)
				INTO  	tTotUnallottedInflowAmount
				FROM    ConsTxnGTempTbl_Custom
				WHERE   UnitHolderID 	= EachRec.UnitHolderID
				AND     ToFundID		= EachRec.FundID
				AND		AmountApplied	> 0;
				tSumUnAllottedInflowAmount := tSumUnAllottedInflowAmount + NVL (tTotUnallottedInflowAmount,0);
				Dbg('11tTotUnallottedInflowAmount=>' || tTotUnallottedInflowAmount);
				IF tTotUnallottedInflowAmount > 0 THEN
					tTotUnAllottedInflowUnits := tTotUnallottedInflowAmount / tNAV;
					spCmnRound 
					(
					 tTotUnAllottedInflowUnits,
					 tRoundOffTruncate, 
					 tNoOfDecimalsForUnits,
					 NULL,
					 tErrorCode,
					 tErrorMsg,
					 tErrorNumber,
					 tErrorProc,
					 tTotUnAllottedInflowUnits
					);
					Dbg('12tTotUnAllottedInflowUnits=>' || tTotUnAllottedInflowUnits);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Starts
					tSumUnAllottedInflowUnits_A	 :=  tSumUnAllottedInflowUnits_A + NVL(tTotUnAllottedInflowUnits,0);	
					Dbg('12tTotUnAllottedInflowUnits-and-tSumUnAllottedInflowUnits_A=>' || tTotUnAllottedInflowUnits ||'-and-'||tSumUnAllottedInflowUnits_A);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Ends
				END IF;
				
				Dbg ('FX conversion for UnAllotted Txn ');
				--------------------------------------------
				-- FX conversion for UnAllotted Txn, Taking only the Latest Available Exchange Rate
				-- and not based on FX Deal and FX value date combination
				-- in such case user should had Enriched the FX well before auto redemption batch process
				-- execution
				---------------------------------------------
				-- 1H -- INFLOW
				tTotUnallottedInflowAmount := 0;
				FOR EachTxn IN (
								SELECT  TransactionCurrencyAmount, SourceID, TransactionCurrency
								FROM    ConsTxnGTempTbl_Custom
								WHERE   UnitHolderID 	= EachRec.UnitHolderID
								AND     FundID			= EachRec.FundID
								AND     TransactionMode = 'A'
								AND		AmountApplied	IS NULL
								AND 	TransactionType IN ('02','07')
							   )
				LOOP
					tAmountApplied := 0;
					IF tFBC <> EachTxn.TransactionCurrency THEN
					    pkgMCcyBatch.spCalcExchAmt
					    (
					        EachTxn.TransactionCurrency,
					        tFBC,
					        EachTxn.SourceID,
					        EachTxn.TransactionCurrencyAmount,
					        TRUE,
					        ipAppDate,
					        ipAppDate,
					        'E',
					        tKeyString,
					        pkgGlobal.UserID,
					        tNumExchangeRate,
					        tAmountApplied,
					        tEuroEquivalent,
					        tRateType,
					        tBuySRCSerialNo,
					        tSellSRCSerialNo,
					        tDerivedSRCSerialNo,
					        tErrorCode,
					        tErrorNumber,
					        tErrorMsg,
					        tErrorProc
					    );
					END IF;
					Dbg ('tAmountApplied : ' || tAmountApplied);
					tTotUnallottedInflowAmount :=  tTotUnallottedInflowAmount + NVL(tAmountApplied,0);
				END LOOP;
				tSumUnAllottedInflowAmount := tSumUnAllottedInflowAmount + NVL(tTotUnallottedInflowAmount,0);
				Dbg('13tTotUnallottedInflowAmount=>' || tTotUnallottedInflowAmount);
				IF tTotUnallottedInflowAmount > 0 THEN
					tTotUnAllottedInflowUnits 	:= tTotUnallottedInflowAmount / tNAV;
					spCmnRound 
					(
					 tTotUnAllottedInflowUnits,
					 tRoundOffTruncate, 
					 tNoOfDecimalsForUnits,
					 NULL,
					 tErrorCode,
					 tErrorMsg,
					 tErrorNumber,
					 tErrorProc,
					 tTotUnAllottedInflowUnits
					);			
					Dbg('14tTotUnAllottedInflowUnits=>' || tTotUnAllottedInflowUnits);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Starts
					tSumUnAllottedInflowUnits_A	 :=  tSumUnAllottedInflowUnits_A + NVL(tTotUnAllottedInflowUnits,0);	
					Dbg('14tTotUnAllottedInflowUnits-and-tSumUnAllottedInflowUnits_A=>' || tTotUnAllottedInflowUnits ||'-and-'||tSumUnAllottedInflowUnits_A);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Ends
				END IF;
				-- 2H -- OUTFLOW
				tTotUnallottedOutflowAmount := 0;
				FOR EachTxn IN (
								SELECT  TransactionCurrencyAmount, SourceID, TransactionCurrency
								FROM    ConsTxnGTempTbl_Custom
								WHERE   UnitHolderID 	= EachRec.UnitHolderID
								AND     FundID			= EachRec.FundID
								AND     TransactionMode = 'A'
								AND		AmountApplied	IS NULL
								AND 	TransactionType NOT IN ('02','07')
							   )
				LOOP
					tAmountApplied := 0;
					IF tFBC <> EachTxn.TransactionCurrency THEN
						pkgMCcyBatch.spCalcExchAmt
						(
						 EachTxn.TransactionCurrency,
						 tFBC,
						 EachTxn.SourceID,
						 EachTxn.TransactionCurrencyAmount,
						 TRUE,
						 ipAppDate,
						 ipAppDate,
						 'E',
						 tKeyString,
						 pkgGlobal.UserID,
						 tNumExchangeRate,
						 tAmountApplied,
						 tEuroEquivalent,
						 tRateType,
						 tBuySRCSerialNo,
						 tSellSRCSerialNo,
						 tDerivedSRCSerialNo,
						 tErrorCode,
						 tErrorNumber,
						 tErrorMsg,
						 tErrorProc
						);
					END IF;
					Dbg ('tAmountApplied : ' || tAmountApplied);
					tTotUnallottedOutflowAmount :=  tTotUnallottedOutflowAmount + NVL (tAmountApplied,0);
				END LOOP;
				tSumUnAllottedOutflowAmount :=  tSumUnAllottedOutflowAmount + NVL (tTotUnallottedOutflowAmount,0);
				Dbg('15tTotUnallottedOutflowAmount'|| tTotUnallottedOutflowAmount );
				IF tTotUnallottedOutflowAmount > 0 THEN
					tTotUnAllottedOutflowUnits 	:= tTotUnallottedOutflowAmount / tNAV;
					spCmnRound 
					(
					 tTotUnAllottedOutflowUnits,
					 tRoundOffTruncate, 
					 tNoOfDecimalsForUnits,
					 NULL,
					 tErrorCode,
					 tErrorMsg,
					 tErrorNumber,
					 tErrorProc,
					 tTotUnAllottedOutflowUnits
					);			
					tSumUnAllottedOutflowUnits_A :=  tSumUnAllottedOutflowUnits_A + NVL(tTotUnAllottedOutflowUnits,0);
					Dbg('16tTotUnAllottedOutflowUnits-and-tSumUnAllottedOutflowUnits_A=>' || tTotUnAllottedOutflowUnits ||'-and-'||tSumUnAllottedOutflowUnits_A);
				END IF;	
				--3H -- INFLOW -- 05
				tTotUnallottedInflowAmount := 0;
				FOR EachTxn IN (
								SELECT  TransactionCurrencyAmount, SourceID, TransactionCurrency
								FROM    ConsTxnGTempTbl_Custom
								WHERE   ToUnitHolderID 	= EachRec.UnitHolderID
								AND     FundID			= EachRec.FundID
								AND     TransactionMode = 'A'
								AND		AmountApplied	IS NULL
							   )
				LOOP
					tAmountApplied := 0;
					pkgMCcyBatch.spCalcExchAmt
					(
					 EachTxn.TransactionCurrency,
					 tFBC,
					 EachTxn.SourceID,
					 EachTxn.TransactionCurrencyAmount,
					 TRUE,
					 ipAppDate,
					 ipAppDate,
					 'E',
					 tKeyString,
					 pkgGlobal.UserID,
					 tNumExchangeRate,
					 tAmountApplied,
					 tEuroEquivalent,
					 tRateType,
					 tBuySRCSerialNo,
					 tSellSRCSerialNo,
					 tDerivedSRCSerialNo,
					 tErrorCode,
					 tErrorNumber,
					 tErrorMsg,
					 tErrorProc
					);
					Dbg ('tAmountApplied : ' || tAmountApplied);
					tTotUnallottedInflowAmount :=  tTotUnallottedInflowAmount + NVL(tAmountApplied,0);
				END LOOP;
				tSumUnAllottedInflowAmount := tSumUnAllottedInflowAmount + NVL (tTotUnallottedInflowAmount,0);
				Dbg('17tTotUnallottedInflowAmount=>' || tTotUnallottedInflowAmount );
				IF tTotUnallottedInflowAmount > 0 THEN
					tTotUnAllottedInflowUnits 	:= tTotUnallottedInflowAmount / tNAV;
					spCmnRound 
					(
					 tTotUnAllottedInflowUnits,
					 tRoundOffTruncate, 
					 tNoOfDecimalsForUnits,
					 NULL,
					 tErrorCode,
					 tErrorMsg,
					 tErrorNumber,
					 tErrorProc,
					 tTotUnAllottedInflowUnits
					);			
					Dbg('18tTotUnAllottedInflowUnits=>' || tTotUnAllottedInflowUnits);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Starts
					tSumUnAllottedInflowUnits_A	 :=  tSumUnAllottedInflowUnits_A + NVL(tTotUnAllottedInflowUnits,0);	
					Dbg('18tTotUnAllottedInflowUnits-and-tSumUnAllottedInflowUnits_A=>' || tTotUnAllottedInflowUnits ||'-and-'||tSumUnAllottedInflowUnits_A);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Ends
				END IF;
				--4H -- INFLOW -- 04
				tTotUnallottedInflowAmount := 0;
				FOR EachTxn IN (
								SELECT  TransactionCurrencyAmount, SourceID, TransactionCurrency
								FROM    ConsTxnGTempTbl_Custom
								WHERE   UnitHolderID 	= EachRec.UnitHolderID
								AND     ToFundID		= EachRec.FundID
								AND     TransactionMode = 'A'
								AND		AmountApplied	IS NULL
							   )
				LOOP
					tAmountApplied := 0;
					pkgMCcyBatch.spCalcExchAmt
					(
					 EachTxn.TransactionCurrency,
					 tFBC,
					 EachTxn.SourceID,
					 EachTxn.TransactionCurrencyAmount,
					 TRUE,
					 ipAppDate,
					 ipAppDate,
					 'E',
					 tKeyString,
					 pkgGlobal.UserID,
					 tNumExchangeRate,
					 tAmountApplied,
					 tEuroEquivalent,
					 tRateType,
					 tBuySRCSerialNo,
					 tSellSRCSerialNo,
					 tDerivedSRCSerialNo,
					 tErrorCode,
					 tErrorNumber,
					 tErrorMsg,
					 tErrorProc
					);
					Dbg ('tAmountApplied : ' || tAmountApplied);
					tTotUnallottedInflowAmount :=  tTotUnallottedInflowAmount + NVL(tAmountApplied,0);
				END LOOP;
				tSumUnAllottedInflowAmount :=  tSumUnAllottedInflowAmount + NVL (tTotUnallottedInflowAmount,0);
				Dbg('19tTotUnallottedInflowAmount=>' || tTotUnallottedInflowAmount );
				IF tTotUnallottedInflowAmount > 0 THEN
					tTotUnAllottedInflowUnits 	:= tTotUnallottedInflowAmount / tNAV;
					spCmnRound 
					(
					 tTotUnAllottedInflowUnits,
					 tRoundOffTruncate, 
					 tNoOfDecimalsForUnits,
					 NULL,
					 tErrorCode,
					 tErrorMsg,
					 tErrorNumber,
					 tErrorProc,
					 tTotUnAllottedInflowUnits
					);			
					Dbg('20tTotUnAllottedInflowUnits=>' || tTotUnAllottedInflowUnits);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Starts
					tSumUnAllottedInflowUnits_A	 :=  tSumUnAllottedInflowUnits_A + NVL(tTotUnAllottedInflowUnits,0);	
					Dbg('20tTotUnAllottedInflowUnits-and-tSumUnAllottedInflowUnits_A=>' || tTotUnAllottedInflowUnits ||'-and-'||tSumUnAllottedInflowUnits_A);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Ends
				END IF;
				Dbg ('EachRec.UnitBalance : ' 			|| EachRec.UnitBalance);
				Dbg ('tSumUnAllottedInflowUnits_U : ' 	|| tSumUnAllottedInflowUnits_U);
				Dbg ('tSumUnAllottedOutflowUnits_U : ' 	|| tSumUnAllottedOutflowUnits_U);
				Dbg ('tSumUnAllottedOutflowUnits_A : ' 	|| tSumUnAllottedOutflowUnits_A);
				Dbg ('tSumUnAllottedInflowAmount : ' 	|| tSumUnAllottedInflowAmount);
				Dbg ('tSumUnAllottedOutflowAmount : ' 	|| tSumUnAllottedOutflowAmount);
				Dbg ('tSumUnAllottedInflowUnits_A : '   || tSumUnAllottedInflowUnits_A);
				
				
				/**************************************/
				-- summing up all Alloted And UnAlloted units  and unallotted amount
				/**************************************/
				tTotalUnitBalance :=  EachRec.UnitBalance 			+ 
									  EachRec.ProvisionalUnits 		+ 
									  EachRec.BlockedUnits			+
									  tSumUnAllottedInflowUnits_U	-
									  tSumUnAllottedOutflowUnits_U;

				Dbg('tTotalUnitBalance=>' || tTotalUnitBalance);
				tAccrualAmt :=  tTotalUnitBalance * tNAV;
				
				tAccrualAmt := tAccrualAmt 					+ 
							   tSumUnAllottedInflowAmount 	-
							   tSumUnAllottedOutflowAmount;
				
				Dbg ('tAccrualAmt : ' || tAccrualAmt);
				-- but still in later part.. this fetch has to be redefined ... in order to fetch each UH
				BEGIN
					SELECT 	ModuleID,
							AgentCode, 
							BranchCode
					INTO	l_Utdtxn01.v_ConsolidatedTxnTbl.ModuleID, 
							l_Utdtxn01.v_ConsolidatedTxnTbl.AgentCode, 
							l_Utdtxn01.v_ConsolidatedTxnTbl.BranchCode
					FROM 	UnitHolderTbl
					WHERE 	UnitHolderID = EachRec.UnitHolderID;
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						Dbg ('its here now');
				END;
				IF tGORSourceID IS NULL THEN
					tSourceID := tSourceIDTbl (l_Utdtxn01.v_ConsolidatedTxnTbl.ModuleID);
				END IF;	

				IF tFBC <> tMinHoldingCurrency THEN
					pkgMCcyBatch.spCalcExchAmt
					(
					 tFBC,
					 tMinHoldingCurrency,
					 tSourceID,
					 tAccrualAmt,
					 TRUE,
					 ipAppDate,
					 ipAppDate,
					 'E',
					 tKeyString,
					 pkgGlobal.UserID,
					 tNumExchangeRate,
					 tAccrualAmt,
					 tEuroEquivalent,
					 tRateType,
					 tBuySRCSerialNo,
					 tSellSRCSerialNo,
					 tDerivedSRCSerialNo,
					 tErrorCode,
					 tErrorNumber,
					 tErrorMsg,
					 tErrorProc
					);
					Dbg ('tAccrualAmt1=> ' || tAccrualAmt);
				END IF;

				IF tAccrualAmt <= tAMCMinHoldingAmt THEN
					l_Utdtxn01.v_ConsolidatedTxnTbl.TransactionNumber		  := NULL;
					l_Utdtxn01.v_ConsolidatedTxnTbl.FundID                    := EachRec.FundID;
					l_Utdtxn01.v_ConsolidatedTxnTbl.UnitHolderID              := EachRec.UnitHolderID;
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Starts
					--considering sum of Unalloted Inflow Units ,from both Amount based and Unit based transaction for calculating the Units Applied 
					--tUnitsApplied := EachRec.UnitBalance - (tSumUnAllottedOutflowUnits_U + tSumUnAllottedOutflowUnits_A);
					tUnitsApplied := EachRec.UnitBalance + tSumUnAllottedInflowUnits_U + tSumUnAllottedInflowUnits_A - (tSumUnAllottedOutflowUnits_U + tSumUnAllottedOutflowUnits_A);
					--Chandrakanth@UAT/1188 Changes 20-AUG-20 Ends
					Dbg ('tUnitsApplied : ' || tUnitsApplied);
					--FCIS_12.4.0.0.0$HSBCHK_R6 :: IUT1 #33 :: POOJA YADAV :: 05-APR-2018 :: STARTS 
					--Harish@UAT/1188 Changes 20-AUG-20 Starts
					BEGIN
					--Harish@UAT/1188 Changes 20-AUG-20 Ends
					SELECT AllKycReceived
					INTO   l_UTDTXN01.V_ConsolidatedTxnTbl.KYCReceived
					FROM   UnitholderDetailTbl 
					WHERE  UnitholderID = EachRec.UnitHolderID;
					--Harish@UAT/1188 Changes 20-AUG-20 Starts
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							DBG('OFSHK In NO_DATA_FOUND EXCEPTION. Failed to get data from UnitholderDetailTbl');
							l_UTDTXN01.V_ConsolidatedTxnTbl.KYCReceived := 0;
						WHEN OTHERS THEN
							DBG('OFSHK In OTHERS EXCEPTION. Failed to get data from UnitholderDetailTbl');
							l_UTDTXN01.V_ConsolidatedTxnTbl.KYCReceived := 0;
					END;
					--Harish@UAT/1188 Changes 20-AUG-20 Ends
					--FCIS_12.4.0.0.0$HSBCHK_R6 :: IUT1 #33 :: POOJA YADAV :: 05-APR-2018 :: ENDS
					IF tLinkToUnsettledInflows <> 0 THEN
						tUnitsApplied := tUnitsApplied + EachRec.ProvisionalUnits;
						Dbg ('tUnitsApplied after adding Provisional units : ' || tUnitsApplied);
					END IF;
					IF tUnitsApplied > 0 THEN
						l_Utdtxn01.v_ConsolidatedTxnTbl.UnitsApplied			  	:= tUnitsApplied;
						l_Utdtxn01.v_ConsolidatedTxnTbl.TransactionMode 		  	:= 'U';
						l_Utdtxn01.v_ConsolidatedTxnTbl.TransactionType			  	:= '03';
						l_Utdtxn01.v_ConsolidatedTxnTbl.RefType					  	:= '99';
						l_Utdtxn01.v_ConsolidatedTxnTbl.TransactionDate				:= ipAppDate;
						l_Utdtxn01.v_ConsolidatedTxnTbl.PaymentMode               	:= 'T';
						l_Utdtxn01.v_ConsolidatedTxnTbl.SubPaymentMode            	:= 'T';
						l_Utdtxn01.v_ConsolidatedTxnTbl.TransactionCurrency       	:= tFBC;
						l_Utdtxn01.v_ConsolidatedTxnTbl.CommunicationMode		  	:= 'DI';
		
						l_Utdtxn01.v_ConsolidatedTxnTbl.PolicyNumber			  	:= EachRec.PolicyNumber;
						l_Utdtxn01.v_ConsolidatedTxnTbl.ProductID			      	:= EachRec.ProductID;
						l_Utdtxn01.v_ConsolidatedTxnTbl.Maker_ID              	  	:= pkgGlobal.UserID;
						l_Utdtxn01.v_ConsolidatedTxnTbl.Maker_dt_Stamp            	:= ipAppDate;
						l_Utdtxn01.v_ConsolidatedTxnTbl.Checker_ID                	:= 'SYSTEM';
						l_Utdtxn01.v_ConsolidatedTxnTbl.Checker_DT_Stamp          	:= ipAppDate;
						l_Utdtxn01.v_ConsolidatedTxnTbl.Remarks					  	:= 'User Initiated Auto Redemption';
						l_Utdtxn01.v_ConsolidatedTxnTbl.Auth_Stat				  	:= 'A';
						l_Utdtxn01.v_ConsolidatedTxnTbl.SentToRegistrar        	  	:= 0;
						l_Utdtxn01.v_ConsolidatedTxnTbl.AcknowledgementPrinted 	  	:= 0;
						l_Utdtxn01.v_ConsolidatedTxnTbl.ConfirmationPrinted    	  	:= 0;
						l_Utdtxn01.v_ConsolidatedTxnTbl.Mod_No 					  	:= 1;
						l_Utdtxn01.v_ConsolidatedTxnTbl.GrossOrNet				  	:= 'G';
						l_Utdtxn01.v_ConsolidatedTxnTbl.ExchangeRateStatus		  	:= 'C';			
						l_Utdtxn01.v_consolidatedtxntbl.DeliveryOption        	  	:= 'R';
					
						l_Utdtxn01.v_ConsolidatedTxnTbl.UhIdOrRefNo				  	:= 'U';
						l_Utdtxn01.v_ConsolidatedTxnTbl.ExchangeRateApplied		  	:= 1;
						l_Utdtxn01.v_ConsolidatedTxnTbl.OverrideExchangeRate      	:= 'N';
						l_Utdtxn01.v_ConsolidatedTxnTbl.AmountApplied			  	:= 0;
						l_Utdtxn01.v_ConsolidatedTxnTbl.ClearingDate 			  	:= NULL;
						l_Utdtxn01.v_ConsolidatedTxnTbl.Issued					  	:= 0;
						l_Utdtxn01.v_ConsolidatedTxnTbl.CertReqd				  	:= 0;
						l_Utdtxn01.v_ConsolidatedTxnTbl.SingleCert				  	:= 0;
						l_Utdtxn01.v_ConsolidatedTxnTbl.PaymentStatus			  	:= 'A';
						l_Utdtxn01.v_ConsolidatedTxnTbl.LoiApplicable			  	:= 0;

						l_Utdtxn01.v_consolidatedtxntbl.SourceEntityID  			:= tAMCID;
						l_Utdtxn01.v_ConsolidatedTxnTbl.SourceID					:= tSourceID;
						l_Utdtxn01.v_ConsolidatedTxnTbl.TransactionSubType        	:= '1';
						l_Utdtxn01.v_ConsolidatedTxnTbl.FromPriceDate        		:= ipAppDate;
						
						tUHBankDetailsRec := sfGetUHBankDetails_h_Custom
						(
						 l_Utdtxn01.v_ConsolidatedTxnTbl.UnitHolderID,
						 tFBC,
						 l_Utdtxn01.v_ConsolidatedTxnTbl.FundID,
						 l_Utdtxn01.v_ConsolidatedTxnTbl.TransactionType,
						 NULL,
						 'T'
						);
						IF tUHBankDetailsRec.AccountNumber IS NOT NULL THEN
							l_Utdtxn01.v_TxnSettlementTbl(1).DraweeBankCode 					:= tUHBankDetailsRec.BankCode;
							l_Utdtxn01.v_TxnSettlementTbl(1).DraweeBranchName 					:= tUHBankDetailsRec.BranchCode;
							l_Utdtxn01.v_TxnSettlementTbl(1).PaymentType 						:= 'S';
							l_Utdtxn01.v_TxnSettlementTbl(1).TransferAccountCurrency 			:= tUHBankDetailsRec.AccountCurrency;
							l_Utdtxn01.v_TxnSettlementTbl(1).TransferAccountHolderName 			:= tUHBankDetailsRec.AccountName;
							l_Utdtxn01.v_TxnSettlementTbl(1).TransferAccountNumber 				:= tUHBankDetailsRec.AccountNumber;
							l_Utdtxn01.v_TxnSettlementTbl(1).TransferAccountType 				:= tUHBankDetailsRec.AccountType;
							l_Utdtxn01.v_TxnSettlementTbl(1).TransferBranchCode 				:= tUHBankDetailsRec.BranchCode;
							l_Utdtxn01.v_TxnSettlementTbl(1).Maker_ID 							:= pkgGlobal.UserID;
							l_Utdtxn01.v_TxnSettlementTbl(1).Maker_Dt_Stamp 					:= ipAppDate;
							l_Utdtxn01.v_TxnSettlementTbl(1).Mod_No 							:= 1;
							l_Utdtxn01.v_TxnSettlementTbl(1).LastModifiedUser 					:= NULL;
							l_Utdtxn01.v_TxnSettlementTbl(1).LastModifiedDate 					:= NULL;
							l_Utdtxn01.v_TxnSettlementTbl(1).PaymentCurrency					:= tFBC; 
							l_Utdtxn01.v_TxnSettlementTbl(1).Paid 								:= 0;
							l_Utdtxn01.v_TxnSettlementTbl(1).PaymentAlternateAmount 			:= 0;
							l_Utdtxn01.v_TxnSettlementTbl(1).BankCharges 						:= 0;
							l_Utdtxn01.v_TxnSettlementTbl(1).PaymentCharges 					:= 0;
							l_Utdtxn01.v_TxnSettlementTbl(1).ExchangeRateSource 				:= tSourceID;
							l_Utdtxn01.v_TxnSettlementTbl(1).SettlementDueDate 					:= ipAppDate;
						ELSE
							tErrorCode := 'E-NOBANKDET';
							tErrorMsg  := 'No Bank details maintained';
							Dbg ('No Bank details maintained');
							RAISE FetchNext;
						END IF;
						--Filling Intermediatry details
						tBrokerCount := 1;
						FOR EachRec1 IN c_UHIntermediary (EachRec.UnitHolderID) 
						LOOP
							l_Utdtxn01.v_vw_TxnIntermediaryTbl(tBrokerCount) .TransactionNumber := l_Utdtxn01.v_ConsolidatedTxnTbl.TransactionNumber;
							l_Utdtxn01.v_vw_TxnIntermediaryTbl(tBrokerCount) .ReferenceNumber 	:= l_Utdtxn01.v_ConsolidatedTxnTbl.ReferenceNumber;
							l_Utdtxn01.v_vw_TxnIntermediaryTbl(tBrokerCount) .EntityID 			:= EachRec1.EntityID;
							l_Utdtxn01.v_vw_TxnIntermediaryTbl(tBrokerCount) .EntityType 		:= EachRec1.EntityType;
							l_Utdtxn01.v_vw_TxnIntermediaryTbl(tBrokerCount) .SplitPercentage 	:= EachRec1.SplitPercent;
							l_Utdtxn01.v_vw_TxnIntermediaryTbl(tBrokerCount) .FromOrToLeg 		:= 'F';
							tBrokerCount 														:= tBrokerCount + 1;
						END LOOP;
						
						pkgTransactionBll.PkgTxnAddInfo.CalledFrom								:= 'S';
						pkgTransactionBll.PkgTxnAddInfo.AutoAuth          						:= 1;
						pkgTransactionBll.PkgTxnAddInfo.AutoAuthFnCode    						:= 'BULKUPLOAD';
						pkgTransactionBll.PkgTxnAddInfo.AdjustmentTxn     						:= 'N';
						pkgTransactionBll.PkgTxnAddInfo.ConfirmTransaction 						:= TRUE;
						pkgTransactionBll.PkgTxnAddInfo.DoNonTaxLimitCheck 						:= FALSE;
						pkgTransaction_h_Custom.pkgAutoRedemptionTxn							:= 'Y';	
						
						------------- Calling fn_Gen_Transaction for to create a new Transaction ---------- 
						--- this will just do bulk collect into pl/sql tbl and will not insert record into tbl

						IF NOT pkgTransaction.fn_Gen_Transaction (l_Utdtxn01, tErrorCode, tErrorMsg) THEN
						------------- Calling fn_Gen_Transaction for to create a new Transaction ---------- 

							IF OVPKS.gl_TblError.COUNT > 0 THEN
								FOR I IN OVPKS.gl_TblError.FIRST .. OVPKS.gl_TblError.LAST LOOP
									IF SUBSTR(OVPKS.gl_TblError(I).Err_Code, 1, 3) <> 'ST-' AND SUBSTR(OVPKS.gl_TblError(I).Err_Code, 1, 2) <> 'W-' THEN
										Dbg('tErrorCode=>' || tErrorCode);
										tErrorCode := OVPKS.gl_TblError(I).Err_Code;
										IF tErrorCode <> 'I-SUCCESS' THEN
											BEGIN
												SELECT 	Message 
												INTO 	tErrorMsg
												FROM 	Ertb_Msgs
												WHERE 	Err_Code = tErrorCode
												AND		LANGUAGE = GLOBAL.Lang;
											EXCEPTION
												WHEN NO_DATA_FOUND THEN
													tErrorMsg := NULL;
											END; 
											EXIT;
										END IF;
									END IF;
								END LOOP;
							END IF;
							OVPKSS.PR_InitErrTbl;
							Dbg ('Error Code Is :' || tErrorCode);
							Dbg ('Error Msg Is  :' || tErrorMsg);
							RAISE FetchNext;		
						END IF;
						
						-- do bulk collect for custom rec
						I := tAutoRedLogArrayTbl.COUNT + 1;
						DBG('After Looping value of I'||I);
						tAutoRedLogArrayTbl(I).UnitHolderID   		:= EachRec.UnitHolderID;
						tAutoRedLogArrayTbl(I).ErrorCode		 	:= 'I-SUCCESS';
						tAutoRedLogArrayTbl(I).ErrorMessage	 		:= 'Created Successfully';
						tAutoRedLogArrayTbl(I).FundID		 		:= EachRec.FundID;
						tAutoRedLogArrayTbl(I).ProcessedDate		:= ipAppDate;
						tAutoRedLogArrayTbl(I).TransactionNumber	:= l_Utdtxn01.v_ConsolidatedTxnTbl.TransactionNumber;
						tAutoRedLogArrayTbl(I).Maker_ID				:= pkgGlobal.UserID;	
						tTxnCounter := tTxnCounter + 1;
						
						IF tTxnCounter >= tCommitCounter THEN
							----- calling Transaction insert .. this will insert Transaction at bulk----------
							tBlnResult := pkgBulkAuthorize.sfInsertTransactionData;
							----- calling Transaction insert .. this will insert Transaction at bulk----------
							Dbg ('tTxnCounter is greater than tCommitCounter...');
							IF NOT tBlnResult THEN
								Dbg('Error Occurred. So Rollbacking...');
								BEGIN
									ROLLBACK TO TxnSave;
								EXCEPTION
									WHEN OTHERS THEN
										Dbg('Inside when others...');
								END;
								tAutoRedLogArrayTbl.DELETE;
								I := tAutoRedLogArrayTbl.COUNT;
								tAutoRedLogArrayTbl(I).UnitHolderID   		:= NULL;
								tAutoRedLogArrayTbl(I).ErrorCode		 	:= 'I-FAIL';
								tAutoRedLogArrayTbl(I).ErrorMessage	 		:= 'Insert Failed';
								tAutoRedLogArrayTbl(I).FundID		 		:= NULL;
								tAutoRedLogArrayTbl(I).ProcessedDate		:= ipAppDate;
								tAutoRedLogArrayTbl(I).TransactionNumber	:= NULL;
								tAutoRedLogArrayTbl(I).Maker_ID				:= pkgGlobal.UserID;								
							ELSE
								spInsertCustomLog;
								IF NVL (UPPER (ipCommit), 'Y') = 'Y' THEN
									COMMIT;
								END IF;					
							END IF;
							tTxnCounter := 0;
						END IF;
					END IF;
				END IF; -- IF tAccrualAmt <= tAMCMinHoldingAmt AND tAccrualAmt > 0 THEN
			EXCEPTION
				WHEN FetchNext THEN
					I := tAutoRedLogArrayTbl.COUNT + 1;
					tAutoRedLogArrayTbl(I).UnitHolderID   		:= EachRec.UnitHolderID;
					tAutoRedLogArrayTbl(I).ErrorCode			:= tErrorCode;
					tAutoRedLogArrayTbl(I).ErrorMessage	 		:= tErrorMsg;
					tAutoRedLogArrayTbl(I).FundID		 		:= EachRec.FundID;
					tAutoRedLogArrayTbl(I).ProcessedDate		:= ipAppDate;
					tAutoRedLogArrayTbl(I).TransactionNumber	:= Null;
					tAutoRedLogArrayTbl(I).Maker_ID				:= pkgGlobal.UserID;					
			END;
		END LOOP;
	END LOOP;
	
	tBlnResult := pkgBulkAuthorize.sfInsertTransactionData;
	IF NOT tBlnResult THEN
		ROLLBACK;
		tAutoRedLogArrayTbl.DELETE;
		I := tAutoRedLogArrayTbl.COUNT;
		tAutoRedLogArrayTbl(I).UnitHolderID   		:= NULL;
		tAutoRedLogArrayTbl(I).ErrorCode		 	:= 'I-FAIL';
		tAutoRedLogArrayTbl(I).ErrorMessage	 		:= 'Insert Failed';
		tAutoRedLogArrayTbl(I).FundID		 		:= NULL;
		tAutoRedLogArrayTbl(I).ProcessedDate		:= ipAppDate;
		tAutoRedLogArrayTbl(I).TransactionNumber	:= NULL;
		tAutoRedLogArrayTbl(I).Maker_ID				:= pkgGlobal.UserID;								
	END IF;
	IF tAutoRedLogArrayTbl.COUNT > 0 THEN
		spInsertCustomLog;
	END IF;
	spInsertResultTbl
	(
		'I-SUCCESS',
		NULL,
		'Activity Successfully completed',
		'spFMGAutoRedemption_Custom',
		tKeyString,
		20004
	);
	IF NVL (UPPER (ipCommit), 'Y') = 'Y' THEN
		COMMIT;
	END IF;
	l_Utdtxn01 := NULL;
	l_Utdtxn01.v_vw_TxnIntermediaryTbl.DELETE;
	l_Utdtxn01.v_TxnSettlementTbl.DELETE;
EXCEPTION
	WHEN OTHERS THEN
		ROLLBACK;
		l_Utdtxn01 	:= NULL;
		l_Utdtxn01.v_vw_TxnIntermediaryTbl.DELETE;
		l_Utdtxn01.v_TxnSettlementTbl.DELETE;
		Dbg ('Err : ' || SQLERRM);
		Dbg ('Line : ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
		tErrorCode	:= 'E-SQLERR';
		tErrorMsg 	:= SQLERRM;
		spInsertResultTbl
		(
			tErrorCode,
			NULL,
			tErrorMsg,
			'spFMGAutoRedemption_Custom',
			tKeyString,
			20004
		);
		tAutoRedLogArrayTbl.DELETE;
		I := tAutoRedLogArrayTbl.COUNT;
		tAutoRedLogArrayTbl(I).UnitHolderID   		:= NULL;
		tAutoRedLogArrayTbl(I).ErrorCode		 	:= 'I-FAIL';
		tAutoRedLogArrayTbl(I).ErrorMessage	 		:= SQLERRM;
		tAutoRedLogArrayTbl(I).FundID		 		:= NULL;
		tAutoRedLogArrayTbl(I).ProcessedDate		:= ipAppDate;
		tAutoRedLogArrayTbl(I).TransactionNumber	:= NULL;
		tAutoRedLogArrayTbl(I).Maker_ID				:= pkgGlobal.UserID;								
		spInsertCustomLog;
		IF NVL (UPPER (ipCommit), 'Y') = 'Y' THEN
			COMMIT;
		END IF;		
		pkgTransaction_h_Custom.pkgAutoRedemptionTxn := NULL;
		--Harish@UAT/1188 Changes 20-AUG-20 Starts		
		DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
		DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);		
		--Harish@UAT/1188 Changes 20-AUG-20 Ends										
END spFMGAutoRedemption_Custom;
/
