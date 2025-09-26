CREATE OR REPLACE PROCEDURE spAutoUpdUHIDS_DivPref_Custom
(
 ipAppDate			IN		DATE,
 ipUnitHolderID		IN		UnitHolderTbl.UnitHolderID%TYPE
)
/*------------------------------------------------------------------------------------------
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright © 2020  Oracle and/or its affiliates.  All rights reserved.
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
** Written By			: Sathiss B
** Date of Creation    	: 13-May-2018
** Release				: FDD_FCIS_12.4.0.0.0$HSBCHK_R6
** Module				: UT - FMG - UTDUH - Auth
** Object Name			: spAutoUpdUHIDS_DivPref_Custom
** Purpose				: This proc will be used to update/amend the existing system created UH IDS records
**					   	  when UH Dividend Preference is getting modified
**						  Only Maker_ID = SYSTEM, IDS record will get amended
** Caller				: UTDUH - Auth
** Table accessed		: UnitHolderTbl_Custom, IncomeDistributionSetupTbl, IncomeDistributnStupTbl_Custom, ReinvestmentSetupTbl
** Log Tbl 				: AutoCreateUHIDSLogTbl_Custom
**
-----------------------------------------------------------------------------------------------------
CHANGE HISTORY
Changed By		 		:  Praveena
Changed On				:  31st Jan 2020
Changed Reason			:  FCIS_12.4.0.0.0$HSBCHK_R12 ReinvestmentFundID is added under UH Div Preference in UTDUH
-----------------------------------------------------------------------------------------------------
*/
AS
	t_UHBankDetails						UHBankDetailsTbl%ROWTYPE;
	pkgError  							spResultTbl%ROWTYPE;
	FetchNext							EXCEPTION;
	tDistributionMode					UnitHolderTbl_Custom.DistributionMode%TYPE;
	tPaymentMode						UnitHolderTbl_Custom.PaymentMode%TYPE;
	tSubPaymentMode						UnitHolderTbl_Custom.SubPaymentMode%TYPE;
	tPaymentPercent						UnitHolderTbl_Custom.PaymentPercent%TYPE;
	tReinvestmentPercent				UnitHolderTbl_Custom.ReinvestmentPercent%TYPE;
	tMod_No								IncomeDistributionSetupTbl.Mod_No%TYPE;
	tChequePaymentSplit					IncomeDistributionSetupTbl.ChequePaymentSplit%TYPE := 0;
	tTransferPaymentSplit				IncomeDistributionSetupTbl.TransferPaymentSplit%TYPE := 0;
	--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
	tExcludeIPSPaymentOrBulking			UnitHolderTbl_Custom.ExcludeIPSPaymentOrBulking%TYPE;
	tPreferredReinvestmentFundID		UnitHolderTbl_Custom.PreferredReinvestmentFundID%TYPE;
	--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Ends
	--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
	tDivPaymentCcy						UnitHolderTbl_Custom.DIVPAYMENTCCY%TYPE;
	t_UHBenDetails						UHBankDetailsTbl%ROWTYPE;
	t_UHBenDetails_custom				UhbankDetailsTbl_custom%ROWTYPE;
	t_entityBankDetails_custom			EntityBankdetailsTbl_Custom%ROWTYPE;
	t_entityBankDetails					EntityBankdetailsTbl%ROWTYPE;
	tCPFINST							ClientCtryTbl.FunctionApplicable%TYPE;
	tModuleId							Unitholdertbl.Moduleid%TYPE;
	--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5:: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: ends
	--FCIS_14.5.0.0.0$HSBCHK_Sprint7.2 :: GLOBALTA-16710 ::M S POOJA YADAV :: 07-SEP-2022 :: starts
	tREDSETTOAGENT				UnitHolderTbl_Custom.REDSETTOAGENT%TYPE;
	tentityid					ENTITYBASETBL_CUSTOM.ENTITYID%TYPE;
	--FCIS_14.5.0.0.0$HSBCHK_Sprint7.2 :: GLOBALTA-16710 ::M S POOJA YADAV :: 07-SEP-2022 :: ends
	--FCIS_14.5.0.0.0$HSBCHK_Sprint7.5 :: GLOBALTA-17925 ::M S POOJA YADAV :: 11-Oct-2022 :: starts
	tfbc						FundDemographicsTbl.FundBaseCurrency%TYPE;
	--FCIS_14.5.0.0.0$HSBCHK_Sprint7.5 :: GLOBALTA-17925 ::M S POOJA YADAV :: 11-Oct-2022 :: ends
	--TAO J2EE :: CHINMAYA :: Cash_And_Banking_SWUNPROTECT :: 03-OCT-2024 :: Starts
	PKGALL VARCHAR2(3) := 'ALL';
	--TAO J2EE :: CHINMAYA :: Cash_And_Banking_SWUNPROTECT :: 03-OCT-2024 :: Ends
	CURSOR c_IDSRecord
	IS
		--Tarun@HSBC UAT/433 Changes 13-Sep-2018 Start
		--SELECT	a.FundID, DistributionMode, PaymentSplitPercentage, ReinvPercentage, a.Mod_No,
		--		PaymentMode, SubPaymentMode, a.RuleEffectiveDate, b.FundBaseCurrency
		--Tarun@HSBC UAT/433 Changes 13-Sep-2018 End
		SELECT	a.FundID, DistributionMode, NVL(PaymentSplitPercentage,0) PaymentSplitPercentage, NVL(ReinvPercentage,0) ReinvPercentage, a.Mod_No,
				NVL(PaymentMode,'~') PaymentMode, NVL(SubPaymentMode,'~') SubPaymentMode, a.RuleEffectiveDate, b.FundBaseCurrency
				--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
				,c.ExcludeIPSPaymentOrBulking, d.ReinvestmentFundID
				--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: starts
				,a.PaymentCurrency
				--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: ends
				--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Ends				
		FROM 	IncomeDistributionSetupTbl a, FundDemographicsTbl b
				--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
				,IncomeDistributnStupTbl_Custom c, ReinvestmentSetupTbl d
				--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Ends
		WHERE 	a.IDSEntityID		= ipUnitHolderID
		AND		a.IDSEntityType		= 'U'
		AND		a.Maker_ID			= 'SYSTEM'
		AND		a.LatestRule		<> 0
		AND		a.FundID			= b.FundID
		AND		b.LatestRule		<> 0
		AND		b.FundEnabled		<> 0
		--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
		AND		c.IDSEntityID		= a.IDSEntityID
		AND		c.IDSEntityType		= a.IDSEntityType
		AND		c.FundID			= b.FundID
		AND		c.LatestRule		<> 0
		AND		d.IDSEntityID(+)	= c.IDSEntityID
		AND		d.IDSEntityType(+)	= c.IDSEntityType
		AND		d.FundID(+)			= b.FundID
		AND		d.LatestRule(+)		<> 0		
		--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Ends
		;
		--FCIS_14.5.0.0.0$HSBCHK_Sprint7.2 :: GLOBALTA-16710 ::M S POOJA YADAV :: 07-SEP-2022 :: starts
		CURSOR C_FETCHBANK1(ENTITYID_IN ENTITYBANKDETAILSTBL.ENTITYID%TYPE,
					ACCOUNTCURRENCY_IN ENTITYBANKDETAILSTBL.ACCOUNTCURRENCY%TYPE
					)
		IS
		SELECT A.*,B.SORTCODE,B.INTSORTCODE,B.BUILDINGSOCIETYROLLNUMBER,B.INTBUILDINGSOCIETYROLLNUMBER 
		FROM ENTITYBANKDETAILSTBL A , ENTITYBANKDETAILSTBL_CUSTOM B
		WHERE  A.ENTITYID =B.ENTITYID
		AND A.ENTITYTYPE = B.ENTITYTYPE
		AND A.ACCOUNTNUMBER = B.ACCOUNTNUMBER
		AND A.ACCOUNTTYPE = B.ACCOUNTTYPE
		AND A.ACCOUNTCURRENCY = B.ACCOUNTCURRENCY
		AND A.ACCOUNTTYPE = 's'
		AND A.ENTITYID = ENTITYID_IN
		AND A.ACCOUNTCURRENCY = ACCOUNTCURRENCY_IN
		--TAO J2EE :: CHINMAYA :: Cash_And_Banking_SWUNPROTECT :: 03-OCT-2024 :: Starts
		AND B.FUNDFAMILY = PKGALL;
		--TAO J2EE :: CHINMAYA :: Cash_And_Banking_SWUNPROTECT :: 03-OCT-2024 :: Ends

		TYPE ty_FETCHBANK1 IS TABLE OF C_FETCHBANK1%ROWTYPE INDEX BY SIMPLE_INTEGER;
		V_FETCHBANK ty_FETCHBANK1;
		--FCIS_14.5.0.0.0$HSBCHK_Sprint7.2 :: GLOBALTA-16710 ::M S POOJA YADAV :: 07-SEP-2022 :: ends
		--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 31-Jul-2023 :: Starts
		l_PrvPreferredReinvestmentFund		UnitHolderTbl_Custom.PreferredReinvestmentFundID%TYPE;
		lStrDummy							VARCHAR2 (1);
		--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 31-Jul-2023 :: Ends
	PROCEDURE Dbg (p_msg VARCHAR2)
	IS
		l_msg 	VARCHAR2 (32767);
	BEGIN
		l_msg := 'spAutoUpdUHIDS_DivPref_Custom ==>' || p_msg;
		Debug.PR_Debug ('UT' ,l_Msg);
	END Dbg;
	
BEGIN
	-- ExcludeIPSPaymentOrBulking, PreferredReinvestmentFundID, these 2 fields needs to included
	SAVEPOINT IDSSavePoint;
	Dbg ('inside spAutoUpdUHIDS_DivPref_Custom');
	BEGIN
		SELECT	DistributionMode, NVL (PaymentPercent,0), NVL (ReinvestmentPercent,0), PaymentMode, SubPaymentMode
		--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
		,ExcludeIPSPaymentOrBulking, PreferredReinvestmentFundID
		--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: starts
		,DivPaymentCcy
		--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: ends
		--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Ends
		--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16644 ::M S POOJA YADAV :: 07-SEP-2022 :: starts
		,REDSETTOAGENT
		--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16644 ::M S POOJA YADAV :: 07-SEP-2022 :: ends
		INTO	tDistributionMode, tPaymentPercent, tReinvestmentPercent, tPaymentMode, tSubPaymentMode
		--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
		,tExcludeIPSPaymentOrBulking, tPreferredReinvestmentFundID
		--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: starts
		,tDivPaymentCcy
		--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: ends
		--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Ends
		--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16644 ::M S POOJA YADAV :: 07-SEP-2022 :: starts
		,tREDSETTOAGENT
		--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16644 ::M S POOJA YADAV :: 07-SEP-2022 :: ends
		FROM	UnitHolderTbl_Custom
		WHERE 	UnitHolderID 		= ipUnitHolderID
		AND		DistributionMode	IS NOT NULL;
		IF tPaymentMode = 'T' THEN
			tTransferPaymentSplit 	:= 100;
			tChequePaymentSplit 	:= 0;
		ELSIF tPaymentMode = 'Q' THEN
			tTransferPaymentSplit 	:= 0;
			tChequePaymentSplit 	:= 100;
		END IF;
		--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 31-Jul-2023 :: Starts
		-- taking last amended record
		BEGIN
			SELECT	PreferredReinvestmentFundID
			INTO	l_PrvPreferredReinvestmentFund
			FROM	UnitHolderHistoryTbl_Custom
			WHERE 	UnitHolderID = ipUnitHolderID
			--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 28-Aug-2023 :: Starts
			--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 20-Oct-2023 :: Starts
			AND		ChangeLogNo = (
			-- AND		TimeStamp = (
			--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 20-Oct-2023 :: Ends
									-- SELECT	MAX (ChangeLogNo) - 1
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 20-Oct-2023 :: Starts
									-- SELECT	MAX (TimeStamp)
									SELECT	MAX (ChangeLogNo)
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 20-Oct-2023 :: Ends
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 28-Aug-2023 :: Ends
									FROM	UnitHolderHistoryTbl_Custom
									WHERE 	UnitHolderID = ipUnitHolderID
								  )
			;
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
			--Lalatendu :: sonar fixes :: 12-Dec-2022 ::Starts
				-- lStrDummy := NULL;
				Dbg('When No Data Found Error Message ::  '||SUBSTR(SQLERRM, 1, 64));
			--Lalatendu :: sonar fixes :: 12-Dec-2022 ::Ends
			WHEN OTHERS THEN
			--Lalatendu :: sonar fixes :: 12-Dec-2022 ::Starts
				-- lStrDummy := NULL;
				Dbg('When Others Error Message ::  '||SUBSTR(SQLERRM, 1, 64));
			--Lalatendu :: sonar fixes :: 12-Dec-2022 ::Ends
		END;	
		--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 31-Jul-2023 :: Ends
		FOR EachRec IN c_IDSRecord
		LOOP
			BEGIN
			DBG('tDistributionMode:'||tDistributionMode);
			DBG('EachRec.DistributionMode:'||EachRec.DistributionMode);
			DBG('tPaymentPercent:'||tPaymentPercent);
			DBG('EachRec.PaymentSplitPercentage:'||EachRec.PaymentSplitPercentage);
			DBG('tReinvestmentPercent:'||tReinvestmentPercent);
			DBG('EachRec.ReinvPercentage:'||EachRec.ReinvPercentage);
			DBG('tPaymentMode:'||tPaymentMode);
			DBG('EachRec.PaymentMode:'||EachRec.PaymentMode);
			DBG('tSubPaymentMode:'||tSubPaymentMode);
			DBG('EachRec.SubPaymentMode:'||EachRec.SubPaymentMode);
			DBG('tExcludeIPSPaymentOrBulking:'||tExcludeIPSPaymentOrBulking);
			DBG('EachRec.ExcludeIPSPaymentOrBulking:'||EachRec.ExcludeIPSPaymentOrBulking);
			DBG('tPreferredReinvestmentFundID:'||tPreferredReinvestmentFundID);
			DBG('EachRec.ReinvestmentFundID:'||EachRec.ReinvestmentFundID);
			DBG('tDivPaymentCcy:'||tDivPaymentCcy);
			DBG('EachRec.PaymentCurrency:'||EachRec.PaymentCurrency);
			--FCIS_14.5.0.0.0$HSBCHK_Sprint7.5 :: GLOBALTA-17925 ::M S POOJA YADAV :: 11-Oct-2022 :: starts
			SELECT FundBaseCurrency 
			INTO tfbc
			FROM FundDemographicsTbl
			Where Fundid =EachRec.FundID
			--FCIS_14.5.0.0.0$HSBCHK_Sprint7.6 :: internal fix :: starts
			AND LatestRule 		<> 0
			AND	FundEnabled 	<> 0;
			--FCIS_14.5.0.0.0$HSBCHK_Sprint7.6 :: internal fix :: ends
			--FCIS_14.5.0.0.0$HSBCHK_Sprint7.5 :: GLOBALTA-17925 ::M S POOJA YADAV :: 11-Oct-2022 :: ends
				-- if all 7 fields are not getting changed then no changes is required
				IF 	tDistributionMode 		= EachRec.DistributionMode
					AND
					tPaymentPercent			= EachRec.PaymentSplitPercentage
					AND
					tReinvestmentPercent	= EachRec.ReinvPercentage
					AND
					--Tarun@HSBC UAT/433 Changes 13-Sep-2018 Start
					--tPaymentMode 			= EachRec.PaymentMode
					NVL(tPaymentMode,'~') 	= EachRec.PaymentMode
					AND
					--tSubPaymentMode			= EachRec.SubPaymentMode
					NVL(tSubPaymentMode,'~')	= EachRec.SubPaymentMode
					--Tarun@HSBC UAT/433 Changes 13-Sep-2018 End
					--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
					AND
					NVL (tExcludeIPSPaymentOrBulking,'~') = NVL (EachRec.ExcludeIPSPaymentOrBulking,'~')
					AND
					--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 31-Jul-2023 :: Starts
					-- looks pref fund is optional and never used to maintain by user and due to this reinv case IDS level update/insert is happening always
					-- ex: tPreferredReinvestmentFundID = Null ; EachRec.ReinvestmentFundID = 'EGAAJ'
					-- NVL (tPreferredReinvestmentFundID,'~') = NVL (EachRec.ReinvestmentFundID,'~')
					CASE WHEN tPreferredReinvestmentFundID IS NULL AND
							  l_PrvPreferredReinvestmentFund IS NULL
					     THEN
							NVL (EachRec.ReinvestmentFundID,'~')
						 ELSE
							NVL (tPreferredReinvestmentFundID,'~')
					END = NVL (EachRec.ReinvestmentFundID,'~')
					--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30318 :: Sathiss :: 31-Jul-2023 :: Ends
					--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Ends
					--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: starts
					--FCIS_14.5.0.0.0$HSBCHK_Sprint7.5 :: GLOBALTA-17925 ::M S POOJA YADAV :: 11-Oct-2022 :: starts
					--AND NVL(tDivPaymentCcy,'~') = NVL(EachRec.PaymentCurrency,'~')
					AND NVL(tDivPaymentCcy,tFbc) = NVL(EachRec.PaymentCurrency,'~')
					--FCIS_14.5.0.0.0$HSBCHK_Sprint7.5 :: GLOBALTA-17925 ::M S POOJA YADAV :: 11-Oct-2022 :: ends
					--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: ends
				THEN
					Dbg ('no change made in UH Dividend Preference Data, so returning');
					RETURN;
				ELSE
					Dbg ('inside update/insert part');	
					t_UHBankDetails := NULL;
					IF tDistributionMode IN ('P','B') AND tPaymentMode = 'T' THEN
						t_UHBankDetails := sfGetUHBankDetails_h_Custom
											(
											 ipUnitHolderID,
											 --FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: starts
											 --EachRec.FundBaseCurrency,
											 NVL(tDivPaymentCcy,EachRec.FundBaseCurrency),
											 --FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: ends
											 EachRec.FundID,
											 'DP', -- Dividend
											 NULL,
											 tSubPaymentMode
											);
						DBG('t_UHBankDetails.BankCode:'||t_UHBankDetails.BankCode);
						DBG('t_UHBankDetails.BranchCode:'||t_UHBankDetails.BranchCode);
						DBG('t_UHBankDetails.AccountType:'||t_UHBankDetails.AccountType);
						DBG('t_UHBankDetails.AccountCurrency:'||t_UHBankDetails.AccountCurrency);
						DBG('t_UHBankDetails.AccountNumber:'||t_UHBankDetails.AccountNumber);
						--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
						BEGIN
							SELECT *
							INTO t_UHBenDetails
							FROM UHBankDetailsTbl
							WHERE UnitholderID = ipUnitHolderID
							AND BANKCODE = t_UHBankDetails.BankCode
							AND BranchCode = t_UHBankDetails.BranchCode
							AND AccountType = t_UHBankDetails.AccountType
							AND AccountCurrency = t_UHBankDetails.AccountCurrency
							AND AccountNumber = t_UHBankDetails.AccountNumber;
							
							SELECT *
							INTO t_UHBenDetails_custom
							FROM UHBANKDETAILSTBL_CUSTOM
							WHERE UnitholderID = ipUnitHolderID
							AND BANKCODE = t_UHBankDetails.BankCode
							AND BranchCode = t_UHBankDetails.BranchCode
							AND AccountType = t_UHBankDetails.AccountType
							AND AccountCurrency = t_UHBankDetails.AccountCurrency
							AND AccountNumber = t_UHBankDetails.AccountNumber;
						EXCEPTION
							WHEN NO_DATA_FOUND THEN 
								DBG('NO DATA');
							WHEN OTHERS THEN
								DBG('Others');
						END;
						--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
						IF t_UHBankDetails.BankCode IS NULL THEN
							RAISE FetchNext;
						END IF;
					END IF;
					-- check whether same day amenedment or is new
					dbg('PaymentCurrency:'||EachRec.PaymentCurrency);
					dbg('tDivPaymentCcy:'||tDivPaymentCcy);
					dbg('t_UHBenDetails.beneficiary:'||t_UHBenDetails.beneficiary);
					--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
					SELECT MODULEID 
					INTO tModuleId
					FROM UNITHOLDERTBL
					WHERE UNITHOLDERID = ipUnitHolderID;
					spCmnCheckClientCtry('CPFINST', tCPFINST,tModuleId);
					IF tCPFINST <> 0 THEN
						BEGIN
							SELECT *
							INTO t_entityBankDetails
							FROM ENTITYBANKDETAILSTBL
							WHERE ENTITYtype='K' --k
							AND ENTITYID = t_UHBankDetails.BANKCODE
							AND ACCOUNTCURRENCY = t_UHBankDetails.AccountCurrency
							AND ACCOUNTTYPE = t_UHBankDetails.AccountType;
							
							SELECT *
							INTO t_entityBankDetails_custom
							FROM ENTITYBANKDETAILSTBL_CUSTOM
							WHERE ENTITYtype='K' --k
							AND ENTITYID = t_UHBankDetails.BANKCODE
							AND ACCOUNTCURRENCY = t_UHBankDetails.AccountCurrency
							AND ACCOUNTTYPE = t_UHBankDetails.AccountType
							--TAO J2EE :: CHINMAYA :: Cash_And_Banking_SWUNPROTECT :: 03-OCT-2024 :: Starts
							AND FUNDFAMILY = PKGALL;
							--TAO J2EE :: CHINMAYA :: Cash_And_Banking_SWUNPROTECT :: 03-OCT-2024 :: Ends
						EXCEPTION 
							WHEN NO_DATA_FOUND THEN
								DBG('NO DATA');
							WHEN OTHERS THEN
								DBG('OTHERS');
						END;
					END IF;
					--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
					--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16710 ::M S POOJA YADAV :: 07-SEP-2022 :: starts
					BEGIN 
						SELECT A.ENTITYID into tentityid
						FROM ENTITYBASETBL_CUSTOM A, UHINTERMEDIARYTBL B
						WHERE A.ENTITYID = B.ENTITYID
						AND A.ENTITYTYPE = B.ENTITYTYPE
						AND B.ENTITYTYPE='A'
						AND B.UNITHOLDERID=ipUnitHolderID
						AND A.AUTHTOCLIENTMONEY='Y';
					EXCEPTION
						WHEN NO_DATA_FOUND THEN 
							DBG('NO DATA');
						WHEN OTHERS THEN
							DBG('OTHERS');
					END;
					IF tentityid IS NOT NULL AND tREDSETTOAGENT='Y' THEN 
						IF C_FETCHBANK1%ISOPEN THEN
							CLOSE C_FETCHBANK1;
						END IF;
						
						IF v_FETCHBANK.COUNT > 0 THEN 
							v_FETCHBANK.DELETE;
						END IF;
						
						OPEN C_FETCHBANK1(tentityid,NVL(tdivpaymentccy,EachRec.FundBaseCurrency));
						Fetch C_FETCHBANK1 BULK COLLECT Into v_FETCHBANK;
						Close C_FETCHBANK1;
					END IF;
					--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16710 ::M S POOJA YADAV :: 07-SEP-2022 :: ends
					
					IF EachRec.RuleEffectiveDate = ipAppDate THEN
						tMod_No	:= EachRec.Mod_No + 1;
						--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
						--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16710 ::M S POOJA YADAV :: 07-SEP-2022 :: ends
						--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-17938 ::M S POOJA YADAV :: 10-OCT-2022 :: STARTS
						--IF tentityid IS NOT NULL AND tREDSETTOAGENT='Y' THEN
						IF tentityid IS NOT NULL AND tREDSETTOAGENT='Y' AND t_UHBankDetails.AccountType NOT IN ('1','2','5') THEN 
						--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-17938 ::M S POOJA YADAV :: 10-OCT-2022 :: STARTS
							DBG('PAY TO AGENT CASE UPDATE');
							IF v_FETCHBANK.COUNT>0 THEN 
								FOR I IN v_FETCHBANK.FIRST..v_FETCHBANK.LAST LOOP
									UPDATE	IncomeDistributionSetupTbl
									SET		DistributionMode			= tDistributionMode, 
											PaymentSplitPercentage		= tPaymentPercent, 
											ReinvPercentage				= tReinvestmentPercent, 
											PaymentMode					= tPaymentMode, 
											SubPaymentMode				= tSubPaymentMode,
											TransferPaymentSplit		= tTransferPaymentSplit,
											ChequePaymentSplit			= tChequePaymentSplit,
											XferBankCode				= v_FETCHBANK(I).BankCode,
											XferBranchCode				= v_FETCHBANK(I).BranchCode,
											XferAccountType				= v_FETCHBANK(I).AccountType,
											XferAccountCurrency			= v_FETCHBANK(I).AccountCurrency,
											XferAccountNumber			= v_FETCHBANK(I).AccountNumber,
											XferAccountHolderName		= v_FETCHBANK(I).AccountName,
											IBAN						= v_FETCHBANK(I).IBAN,
											Mod_No						= tMod_No,
											PaymentCurrency				= NVL(tDivPaymentCcy,EachRec.FundBaseCurrency),
											beneficiary					= v_FETCHBANK(I).beneficiary,
											BeneficiaryIBAN				= v_FETCHBANK(I).beneficiaryiban,
											beneficiaryadd1				= v_FETCHBANK(I).beneficiaryadd1,
											beneficiaryadd2				= v_FETCHBANK(I).beneficiaryadd2,
											beneficiaryadd3				= v_FETCHBANK(I).beneficiaryadd3,
											beneficiarybiccode			= v_FETCHBANK(I).beneficiarybiccode,
											beneficiaryacctno			= v_FETCHBANK(I).beneficiaryacctno,
											beneficiarycode				= v_FETCHBANK(I).beneficiarycode,
											beneficiaryinfo				= v_FETCHBANK(I).beneficiaryinfo,
											intermediary				= v_FETCHBANK(I).intermediary,
											intermediaryadd1			= v_FETCHBANK(I).intermediaryadd1,
											intermediaryadd2			= v_FETCHBANK(I).intermediaryadd2,
											intermediaryadd3			= v_FETCHBANK(I).intermediaryadd3,
											intermediarybiccode			= v_FETCHBANK(I).intermediarybiccode,
											intermediaryacctno			= v_FETCHBANK(I).intermediaryacctno,
											intermediarycode			= v_FETCHBANK(I).intermediarycode,
											intermediaryinfo			= v_FETCHBANK(I).intermediaryinfo,
											FURTHERCREDITNAME			= v_FETCHBANK(I).FURTHERCREDITNAME,
											FURTHERCREDITACCTNO			= v_FETCHBANK(I).FURTHERCREDITACCTNO,
											REFERENCE1					= v_FETCHBANK(I).REFERENCE1,
											REFERENCE2					= v_FETCHBANK(I).REFERENCE2,
											PAYMENTTYPE					= 'E',
											ENTITYTYPE					= 'A',
											ENTITYID					= tentityid
											--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30857 :: Sathiss :: 03-Aug-2023 :: Starts
											,SwiftFormat				= v_FetchBank (i).SwiftFormat
											,BankCharged				= v_FetchBank (i).BankCharged
											--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30857 :: Sathiss :: 03-Aug-2023 :: Ends
									WHERE 	IDSEntityID					= ipUnitHolderID
									AND		FundID						= EachRec.FundID
									AND		IDSEntityType				= 'U'
									AND		LatestRule					<> 0;
									
									UPDATE	IncomeDistributnStupTbl_Custom
									SET		BENSORTCODE					= v_FETCHBANK(I).SortCode,
											BENBUILDINGSOCIETYROLLNO	= v_FETCHBANK(I).BuildingSocietyRollNumber,
											INTSORTCODE					= v_FETCHBANK(I).IntSortCode,
											INTBUILDINGSOCIETYROLLNO	= v_FETCHBANK(I).IntBuildingSocietyRollNumber
									WHERE 	IDSEntityID					= ipUnitHolderID
									AND		FundID						= EachRec.FundID
									AND		IDSEntityType			= 'U'
									AND		LatestRule				<> 0;
								END LOOP;
							END IF;
						ELSIF t_UHBankDetails.AccountType IN ('1','2','5') AND tCPFINST <> 0 Then
						--IF t_UHBankDetails.AccountType IN ('1','2','5') AND tCPFINST <> 0 Then
						--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16710 ::M S POOJA YADAV :: 07-SEP-2022 :: ends
							UPDATE	IncomeDistributionSetupTbl
							SET		DistributionMode			= tDistributionMode, 
									PaymentSplitPercentage		= tPaymentPercent, 
									ReinvPercentage				= tReinvestmentPercent, 
									PaymentMode					= tPaymentMode, 
									SubPaymentMode				= tSubPaymentMode,
									TransferPaymentSplit		= tTransferPaymentSplit,
									ChequePaymentSplit			= tChequePaymentSplit,
									XferBankCode				= t_entityBankDetails.BankCode,
									XferBranchCode				= t_entityBankDetails.BranchCode,
									XferAccountType				= t_entityBankDetails.AccountType,
									XferAccountCurrency			= t_entityBankDetails.AccountCurrency,
									XferAccountNumber			= t_entityBankDetails.AccountNumber,
									XferAccountHolderName		= t_entityBankDetails.AccountName,
									IBAN						= t_entityBankDetails.IBAN,
									Mod_No						= tMod_No,
									--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16644 ::M S POOJA YADAV :: 07-SEP-2022 :: STARTS
									--PaymentCurrency				= tDivPaymentCcy,
									PaymentCurrency				= NVL(tDivPaymentCcy,EachRec.FundBaseCurrency),
									--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16644 ::M S POOJA YADAV :: 07-SEP-2022 :: ENDS
									beneficiary					= t_entityBankDetails.beneficiary,
									BeneficiaryIBAN				= t_entityBankDetails.beneficiaryiban,
									beneficiaryadd1				= t_entityBankDetails.beneficiaryadd1,
									beneficiaryadd2				= t_entityBankDetails.beneficiaryadd2,
									beneficiaryadd3				= t_entityBankDetails.beneficiaryadd3,
									beneficiarybiccode			= t_entityBankDetails.beneficiarybiccode,
									beneficiaryacctno			= t_entityBankDetails.beneficiaryacctno,
									beneficiarycode				= t_entityBankDetails.beneficiarycode,
									beneficiaryinfo				= t_entityBankDetails.beneficiaryinfo,
									intermediary				= t_entityBankDetails.intermediary,
									intermediaryadd1			= t_entityBankDetails.intermediaryadd1,
									intermediaryadd2			= t_entityBankDetails.intermediaryadd2,
									intermediaryadd3			= t_entityBankDetails.intermediaryadd3,
									intermediarybiccode			= t_entityBankDetails.intermediarybiccode,
									intermediaryacctno			= t_entityBankDetails.intermediaryacctno,
									intermediarycode			= t_entityBankDetails.intermediarycode,
									intermediaryinfo			= t_entityBankDetails.intermediaryinfo,
									FURTHERCREDITNAME			= t_entityBankDetails.FURTHERCREDITNAME,
									FURTHERCREDITACCTNO			= t_entityBankDetails.FURTHERCREDITACCTNO,
									REFERENCE1					= t_entityBankDetails.REFERENCE1,
									REFERENCE2					= t_entityBankDetails.REFERENCE2
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30857 :: Sathiss :: 03-Aug-2023 :: Starts
									,SwiftFormat				= t_EntityBankDetails.SwiftFormat
									,BankCharged				= t_EntityBankDetails.BankCharged
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30857 :: Sathiss :: 03-Aug-2023 :: Ends
							WHERE 	IDSEntityID					= ipUnitHolderID
							AND		FundID						= EachRec.FundID
							AND		IDSEntityType				= 'U'
							AND		LatestRule					<> 0;
							
							UPDATE	IncomeDistributnStupTbl_Custom
							SET		BENSORTCODE					= t_entityBankDetails_custom.SortCode,
									BENBUILDINGSOCIETYROLLNO	= t_entityBankDetails_custom.BuildingSocietyRollNumber,
									INTSORTCODE					= t_entityBankDetails_custom.IntSortCode,
									INTBUILDINGSOCIETYROLLNO	= t_entityBankDetails_custom.IntBuildingSocietyRollNumber
							WHERE 	IDSEntityID					= ipUnitHolderID
							AND		FundID						= EachRec.FundID
							AND		IDSEntityType			= 'U'
							AND		LatestRule				<> 0;
						ELSE
						--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
							UPDATE	IncomeDistributionSetupTbl
							SET		DistributionMode			= tDistributionMode, 
									PaymentSplitPercentage		= tPaymentPercent, 
									ReinvPercentage				= tReinvestmentPercent, 
									PaymentMode					= tPaymentMode, 
									SubPaymentMode				= tSubPaymentMode,
									TransferPaymentSplit		= tTransferPaymentSplit,
									ChequePaymentSplit			= tChequePaymentSplit,
									XferBankCode				= t_UHBankDetails.BankCode,
									XferBranchCode				= t_UHBankDetails.BranchCode,
									XferAccountType				= t_UHBankDetails.AccountType,
									XferAccountCurrency			= t_UHBankDetails.AccountCurrency,
									XferAccountNumber			= t_UHBankDetails.AccountNumber,
									XferAccountHolderName		= t_UHBankDetails.AccountName,
									IBAN						= t_UHBankDetails.IBAN,
									Mod_No						= tMod_No,
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
									--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16644 ::M S POOJA YADAV :: 07-SEP-2022 :: STarts
									--PaymentCurrency				= tDivPaymentCcy,
									PaymentCurrency				= NVL(tDivPaymentCcy,EachRec.FundBaseCurrency),
									--FCIS_14.5.0.0.0$HSBCHK_Sprint7.1 :: GLOBALTA-16644 ::M S POOJA YADAV :: 07-SEP-2022 :: ends
									BeneficiaryIBAN				= t_UHBenDetails.beneficiaryiban,
									beneficiary					= t_UHBenDetails.beneficiary,
									beneficiaryadd1				= t_UHBenDetails.beneficiaryadd1,
									beneficiaryadd2				= t_UHBenDetails.beneficiaryadd2,
									beneficiaryadd3				= t_UHBenDetails.beneficiaryadd3,
									beneficiarybiccode			= t_UHBenDetails.beneficiarybiccode,
									beneficiaryacctno			= t_UHBenDetails.beneficiaryacctno,
									beneficiarycode				= t_UHBenDetails.beneficiarycode,
									beneficiaryinfo				= t_UHBenDetails.beneficiaryinfo,
									intermediary				= t_UHBenDetails.intermediary,
									intermediaryadd1			= t_UHBenDetails.intermediaryadd1,
									intermediaryadd2			= t_UHBenDetails.intermediaryadd2,
									intermediaryadd3			= t_UHBenDetails.intermediaryadd3,
									intermediarybiccode			= t_UHBenDetails.intermediarybiccode,
									intermediaryacctno			= t_UHBenDetails.intermediaryacctno,
									intermediarycode			= t_UHBenDetails.intermediarycode,
									intermediaryinfo			= t_UHBenDetails.intermediaryinfo,
									FURTHERCREDITNAME			= t_UHBenDetails.FURTHERCREDITNAME,
									FURTHERCREDITACCTNO			= t_UHBenDetails.FURTHERCREDITACCTNO,
									REFERENCE1					= t_UHBenDetails.REFERENCE1,
									REFERENCE2					= t_UHBenDetails.REFERENCE2
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: ends
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30857 :: Sathiss :: 03-Aug-2023 :: Starts
									,SwiftFormat				= t_UHBenDetails.SwiftFormat
									,BankCharged				= t_UHBenDetails.BankCharged
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30857 :: Sathiss :: 03-Aug-2023 :: Ends
							WHERE 	IDSEntityID					= ipUnitHolderID
							AND		FundID						= EachRec.FundID
							AND		IDSEntityType				= 'U'
							AND		LatestRule					<> 0;
							
							--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
							UPDATE	IncomeDistributnStupTbl_Custom
							SET		BENSORTCODE = t_UHBenDetails_custom.SortCode,
									BENBUILDINGSOCIETYROLLNO = t_UHBenDetails_custom.BuildingSocietyRollNumber,
									INTSORTCODE = t_UHBenDetails_custom.IntSortCode,
									INTBUILDINGSOCIETYROLLNO = t_UHBenDetails_custom.IntBuildingSocietyRollNumber
							WHERE 	IDSEntityID				= ipUnitHolderID
							AND		FundID					= EachRec.FundID
							AND		IDSEntityType			= 'U'
							AND		LatestRule				<> 0;
						END IF;
						--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
						IF tPaymentPercent <> EachRec.PaymentSplitPercentage THEN
							UPDATE	IncomeDistributnStupTbl_Custom
							SET		PymtSplitPercentage		= tPaymentPercent
							WHERE 	IDSEntityID				= ipUnitHolderID
							AND		FundID					= EachRec.FundID
							AND		IDSEntityType			= 'U'
							AND		LatestRule				<> 0;
						END IF;
						--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
						IF NVL (tExcludeIPSPaymentOrBulking,'~') <> NVL (EachRec.ExcludeIPSPaymentOrBulking,'~') THEN
							UPDATE	IncomeDistributnStupTbl_Custom
							SET		ExcludeIPSPaymentOrBulking	= tExcludeIPSPaymentOrBulking
							WHERE 	IDSEntityID					= ipUnitHolderID
							AND		FundID						= EachRec.FundID
							AND		IDSEntityType				= 'U'
							AND		LatestRule					<> 0;
						END IF;	
						--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Ends
						IF 	tDistributionMode 			= 'P'
							AND
							EachRec.DistributionMode	IN ('B','R')
						THEN
							DELETE	FROM ReinvestmentSetupTbl
							WHERE 	IDSEntityID		= ipUnitHolderID
							AND		FundID			= EachRec.FundID
							AND		IDSEntityType	= 'U'
							AND		LatestRule		<> 0;
						END IF;
						IF 	tDistributionMode 			IN ('B','R')
							AND
							EachRec.DistributionMode	IN ('B','R')
							AND
							EachRec.ReinvestmentFundID	<> NVL (tPreferredReinvestmentFundID,'~')
						THEN						
							UPDATE	ReinvestmentSetupTbl
							SET		ReinvestmentFundID	= tPreferredReinvestmentFundID
							WHERE 	IDSEntityID			= ipUnitHolderID
							AND		FundID				= EachRec.FundID
							AND		IDSEntityType		= 'U'
							AND		LatestRule			<> 0;							
						END IF;
						IF 	tDistributionMode 			IN ('B','R')
							AND
							EachRec.DistributionMode	= 'P'
						THEN
							INSERT	INTO ReinvestmentSetupTbl
							(
							 FundID,
							 ReinvestmentUnitHolderID,
							 ReinvestmentFundID,
							 SplitPercentage,
							 RuleEffectiveDate,
							 LatestRule,
							 Auth_Stat,
							 IDSEntityType,
							 IDSEntityID,
							 PolicyNumber,
							 ProductID,
							 TimeStamp,
							 PaymentCurrency				 
							)
							SELECT 	FundID,
									ipUnitHolderID ReinvestmentUnitHolderID,
									--EachRec.FundID ReinvestmentFundID,
									--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: Added for UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
									NVL2 (tPreferredReinvestmentFundID,tPreferredReinvestmentFundID,EachRec.FundID) ReinvestmentFundID,
									--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: Added for UH Pref Re-invest Fund:: 31-Jan-2020:: ends		
									100 SplitPercentage,
									RuleEffectiveDate,
									LatestRule,
									Auth_Stat,
									IDSEntityType,
									IDSEntityID,
									PolicyNumber,
									ProductID,
									ipAppDate,
									NULL PaymentCurrency
							FROM	IncomeDistributionSetupTbl
							WHERE 	IDSEntityID		= ipUnitHolderID
							AND		FundID			= EachRec.FundID
							AND		IDSEntityType	= 'U'
							AND		LatestRule		<> 0;
						END IF;
					ELSE
						-- inserting new rule
						tMod_No	:= 1;
					--FCIS_14.5.0.0.0$HSBCHK_Sprint6.6 :: GLOBALTA-15210 ::M S POOJA YADAV :: 1-AUG-2022 :: Starts
						IF t_UHBankDetails.AccountType IN ('1','2','5') AND tCPFINST <> 0 Then
							INSERT 	INTO IncomeDistributionSetupTbl
							SELECT	FundID
									,tDistributionMode DistributionMode 
									,tPaymentPercent PaymentSplitPercentage 
									,tChequePaymentSplit ChequePaymentSplit 
									,tTransferPaymentSplit TransferPaymentSplit 
									,t_entityBankDetails.BankCode 
									,t_entityBankDetails.BranchCode 
									,t_entityBankDetails.AccountType 
									,t_entityBankDetails.AccountNumber 
									,t_entityBankDetails.AccountCurrency 
									,AgentCode
									,BranchCode
									,Auth_Stat
									,ipAppDate RuleEffectiveDate 
									,LatestRule
									,tMod_No Mod_No
									,Maker_ID
									,ipAppDate Maker_DT_Stamp 
									,Checker_ID
									,ipAppDate Checker_DT_Stamp 
									,tPaymentMode PaymentMode 
									,tSubPaymentMode SubPaymentMode
									--Aman :: GDTA-5256 :: 16-MAY-2024 :: STARTS
									--,PaymentType
									,CASE WHEN TDISTRIBUTIONMODE ='R' THEN NULL
										  WHEN TDISTRIBUTIONMODE ='P' THEN 'S'
										  END AS PAYMENTTYPE
									--Aman :: GDTA-5256 :: 16-MAY-2024 :: ENDS
									,ThirdPartyPaymentReference
									,ThirdPartyPaymentAddress
									,ThirdPartyPaymentCity
									,ThirdPartyPaymentState
									,USState
									,ThirdPartyPaymentZIPCode
									,t_entityBankDetails.AccountName 
									,EntityType
									,EntityID
									,IDSEntityType
									,IDSEntityID
									,t_entityBankDetails.SwiftFormat
									,t_entityBankDetails.BankCharged
									,t_entityBankDetails.Beneficiary
									,t_entityBankDetails.BeneficiaryAdd1
									,t_entityBankDetails.BeneficiaryAdd2
									,t_entityBankDetails.BeneficiaryAdd3
									,t_entityBankDetails.BeneficiaryBICCode
									,t_entityBankDetails.BeneficiaryAcctNo
									,t_entityBankDetails.BeneficiaryCode
									,t_entityBankDetails.BeneficiaryInfo
									,t_entityBankDetails.Intermediary
									,t_entityBankDetails.IntermediaryAdd1
									,t_entityBankDetails.IntermediaryAdd2
									,t_entityBankDetails.IntermediaryAdd3
									,t_entityBankDetails.IntermediaryBICCode
									,t_entityBankDetails.IntermediaryAcctNo
									,t_entityBankDetails.IntermediaryCode
									,t_entityBankDetails.IntermediaryInfo
									,t_entityBankDetails.FurtherCreditName
									,t_entityBankDetails.FurtherCreditAcctNo
									,t_entityBankDetails.Reference1
									,t_entityBankDetails.Reference2
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
									,PolicyNumber
									,ProductID
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
									--PaymentCurrency
									,NVL(tDivPaymentCcy,PaymentCurrency)
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
									,Once_Auth
									,Record_Stat
									,ModuleID
									,t_entityBankDetails.IBAN
									,t_entityBankDetails.BeneficiaryIBAN
									,t_entityBankDetails.IntermediaryIBAN
									,tReinvestmentPercent ReinvPercentage						
							FROM 	IncomeDistributionSetupTbl
							WHERE 	IDSEntityID		= ipUnitHolderID
							AND		IDSEntityType	= 'U'
							AND		FundID			= EachRec.FundID
							AND		Maker_ID		= 'SYSTEM'
							AND		LatestRule		<> 0;
							
							INSERT	INTO IncomeDistributnStupTbl_Custom
							(
							FundID,
							RuleEffectiveDate,
							LatestRule,
							IDSEntityType,
							IDSEntityID,
							MinDivAmount,
							UnclaimedDividend,
							PymtSplitPercentage
							--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
							,ExcludeIPSPaymentOrBulking
							--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: End
							--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
							,BENSORTCODE
							,BENBUILDINGSOCIETYROLLNO
							,INTSORTCODE
							,INTBUILDINGSOCIETYROLLNO
							--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
							)
							SELECT	FundID,
									ipAppDate RuleEffectiveDate,
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-28774 :: Aditya Kapoor :: 04-May-2023 :: Starts
									--1 LatestRule,
									-1 ,
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-28774 :: Aditya Kapoor :: 04-May-2023 :: Ends
									IDSEntityType,
									IDSEntityID,
									MinDivAmount,
									UnclaimedDividend,
									tPaymentPercent PymtSplitPercentage
									--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
									,tExcludeIPSPaymentOrBulking  ExcludeIPSPaymentOrBulking
									--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: End
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
									,t_entityBankDetails_custom.SortCode BenSortcode
									,t_entityBankDetails_custom.BuildingSocietyRollNumber BenBuildingSocietyRollno
									,t_entityBankDetails_custom.IntSortCode IntSortCode
									,t_entityBankDetails_custom.IntBuildingSocietyRollNumber IntBuildingSocietyRollno
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
							FROM	IncomeDistributnStupTbl_Custom	
							WHERE 	IDSEntityID			= ipUnitHolderID
							AND		IDSEntityType		= 'U'
							AND		FundID				= EachRec.FundID
							AND		LatestRule			<> 0;
							
							DBG('ABT TO UPDT LATEST RULE IncomeDistributionSetupTbl');
							-- updating latest rule to 0 for the existing rule effective date
							--FCIS_14.5.0.0.0$HSBCHK_Sprint6.6 :: GLOBALTA-15210 ::M S POOJA YADAV :: 1-AUG-2022 :: STARTS
							UPDATE	IncomeDistributionSetupTbl
							SET		LatestRule			= 0
							WHERE 	IDSEntityID			= ipUnitHolderID
							AND		FundID				= EachRec.FundID
							AND		IDSEntityType		= 'U'
							AND		RuleEffectiveDate	= EachRec.RuleEffectiveDate;
	
							UPDATE	IncomeDistributnStupTbl_Custom
							SET		LatestRule			= 0
							WHERE 	IDSEntityID			= ipUnitHolderID
							AND		FundID				= EachRec.FundID
							AND		IDSEntityType		= 'U'
							AND		RuleEffectiveDate	= EachRec.RuleEffectiveDate;
							--FCIS_14.5.0.0.0$HSBCHK_Sprint6.6 :: GLOBALTA-15210 ::M S POOJA YADAV :: 1-AUG-2022 :: Ends
							--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30493 :: Sathiss :: 10-Jul-2023 :: Starts
							UPDATE	ReinvestmentSetupTbl
							SET		LatestRule			= 0
							WHERE 	IDSEntityID			= ipUnitHolderID
							AND		FundID				= EachRec.FundID
							AND		IDSEntityType		= 'U'
							AND		RuleEffectiveDate	= EachRec.RuleEffectiveDate
							;
							--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30493 :: Sathiss :: 10-Jul-2023 :: Ends							
						ELSE
						--FCIS_14.5.0.0.0$HSBCHK_Sprint6.6 :: GLOBALTA-15210 ::M S POOJA YADAV :: 1-AUG-2022 :: Ends
							INSERT 	INTO IncomeDistributionSetupTbl
							SELECT	FundID
									,tDistributionMode DistributionMode -- modified
									,tPaymentPercent PaymentSplitPercentage -- modified
									,tChequePaymentSplit ChequePaymentSplit -- modified
									,tTransferPaymentSplit TransferPaymentSplit -- modified
									,t_UHBankDetails.BankCode -- modified
									,t_UHBankDetails.BranchCode -- modified
									,t_UHBankDetails.AccountType -- modified
									,t_UHBankDetails.AccountNumber -- modified
									,t_UHBankDetails.AccountCurrency -- modified
									,AgentCode
									,BranchCode
									,Auth_Stat
									,ipAppDate RuleEffectiveDate -- modified
									,LatestRule
									,tMod_No Mod_No -- new
									,Maker_ID
									,ipAppDate Maker_DT_Stamp -- modified
									,Checker_ID
									,ipAppDate Checker_DT_Stamp -- modified
									,tPaymentMode PaymentMode -- modified
									,tSubPaymentMode SubPaymentMode -- modified
									--Aman :: GDTA-5256 :: 16-MAY-2024 :: STARTS
									--,PaymentType
									,CASE WHEN TDISTRIBUTIONMODE ='R' THEN NULL
										  WHEN TDISTRIBUTIONMODE ='P' THEN 'S'
										  END AS PAYMENTTYPE
									--Aman :: GDTA-5256 :: 16-MAY-2024 :: ENDS
									,ThirdPartyPaymentReference
									,ThirdPartyPaymentAddress
									,ThirdPartyPaymentCity
									,ThirdPartyPaymentState
									,USState
									,ThirdPartyPaymentZIPCode
									,t_UHBankDetails.AccountName -- modified
									,EntityType
									,EntityID
									,IDSEntityType
									,IDSEntityID
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30857 :: Sathiss :: 31-Jul-2023 :: Starts
									-- ,SwiftFormat
									-- ,BankCharged
									,t_UHBenDetails.SwiftFormat
									,t_UHBenDetails.BankCharged
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-30857 :: Sathiss :: 31-Jul-2023 :: Ends
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
									/*
									,Beneficiary
									,BeneficiaryAdd1
									,BeneficiaryAdd2
									,BeneficiaryAdd3
									,BeneficiaryBICCode
									,BeneficiaryAcctNo
									,BeneficiaryCode
									,BeneficiaryInfo
									,Intermediary
									,IntermediaryAdd1
									,IntermediaryAdd2
									,IntermediaryAdd3
									,IntermediaryBICCode
									,IntermediaryAcctNo
									,IntermediaryCode
									,IntermediaryInfo
									,FurtherCreditName
									,FurtherCreditAcctNo
									,Reference1
									,Reference2
									*/
									,t_UHBenDetails.Beneficiary
									,t_UHBenDetails.BeneficiaryAdd1
									,t_UHBenDetails.BeneficiaryAdd2
									,t_UHBenDetails.BeneficiaryAdd3
									,t_UHBenDetails.BeneficiaryBICCode
									,t_UHBenDetails.BeneficiaryAcctNo
									,t_UHBenDetails.BeneficiaryCode
									,t_UHBenDetails.BeneficiaryInfo
									,t_UHBenDetails.Intermediary
									,t_UHBenDetails.IntermediaryAdd1
									,t_UHBenDetails.IntermediaryAdd2
									,t_UHBenDetails.IntermediaryAdd3
									,t_UHBenDetails.IntermediaryBICCode
									,t_UHBenDetails.IntermediaryAcctNo
									,t_UHBenDetails.IntermediaryCode
									,t_UHBenDetails.IntermediaryInfo
									,t_UHBenDetails.FurtherCreditName
									,t_UHBenDetails.FurtherCreditAcctNo
									,t_UHBenDetails.Reference1
									,t_UHBenDetails.Reference2
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
									,PolicyNumber
									,ProductID
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
									--PaymentCurrency
									,NVL(tDivPaymentCcy,PaymentCurrency)
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
									,Once_Auth
									,Record_Stat
									,ModuleID
									,t_UHBankDetails.IBAN
									,BeneficiaryIBAN
									,IntermediaryIBAN
									,tReinvestmentPercent ReinvPercentage						
							FROM 	IncomeDistributionSetupTbl
							WHERE 	IDSEntityID		= ipUnitHolderID
							AND		IDSEntityType	= 'U'
							AND		FundID			= EachRec.FundID
							AND		Maker_ID		= 'SYSTEM'
							AND		LatestRule		<> 0;
							
							INSERT	INTO IncomeDistributnStupTbl_Custom
							(
							FundID,
							RuleEffectiveDate,
							LatestRule,
							IDSEntityType,
							IDSEntityID,
							MinDivAmount,
							UnclaimedDividend,
							PymtSplitPercentage
							--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
							,ExcludeIPSPaymentOrBulking
							--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: End
							--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
							,BENSORTCODE
							,BENBUILDINGSOCIETYROLLNO
							,INTSORTCODE
							,INTBUILDINGSOCIETYROLLNO
							--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
							)
							SELECT	FundID,
									ipAppDate RuleEffectiveDate,
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-28774 :: Aditya Kapoor :: 04-May-2023 :: Starts
									--1 LatestRule,
									-1,
									--FCIS_14.5.0.0.0$HSBCMINT :: PROD :: HSSIS-28774 :: Aditya Kapoor :: 04-May-2023 :: Ends
									IDSEntityType,
									IDSEntityID,
									MinDivAmount,
									UnclaimedDividend,
									tPaymentPercent PymtSplitPercentage
									--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
									,tExcludeIPSPaymentOrBulking  ExcludeIPSPaymentOrBulking
									--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: UH Pref Re-invest Fund:: 31-Jan-2020:: End
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Starts
									,t_UHBenDetails_custom.SortCode BenSortcode
									,t_UHBenDetails_custom.BuildingSocietyRollNumber BenBuildingSocietyRollno
									,t_UHBenDetails_custom.IntSortCode IntSortCode
									,t_UHBenDetails_custom.IntBuildingSocietyRollNumber IntBuildingSocietyRollno
									--FCIS_14.5.0.0.0$HSBCHK_Sprint6.5 :: GLOBALTA-14708 ::M S POOJA YADAV :: 8-JUN-2022 :: Ends
							FROM	IncomeDistributnStupTbl_Custom	
							WHERE 	IDSEntityID			= ipUnitHolderID
							AND		IDSEntityType		= 'U'
							AND		FundID				= EachRec.FundID
							AND		LatestRule			<> 0;
							--FCIS_12.4.0.0.0$HSBCHK_R12 :: Sathiss :: Reinvestment Pref Fund :: 22-Jan-2020 :: Start
							IF tDistributionMode IN ('B','R') THEN
								INSERT	INTO ReinvestmentSetupTbl
								(
								FundID,
								ReinvestmentUnitHolderID,
								ReinvestmentFundID,
								SplitPercentage,
								RuleEffectiveDate,
								LatestRule,
								Auth_Stat,
								IDSEntityType,
								IDSEntityID,
								PolicyNumber,
								ProductID,
								TimeStamp,
								PaymentCurrency						 
								)
								SELECT 	FundID,
										IDSEntityID ReinvestmentUnitHolderID,
										--FundID ReinvestmentFundID,
										--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: Added for UH Pref Re-invest Fund:: 31-Jan-2020:: Starts
										NVL2(tPreferredReinvestmentFundID, tPreferredReinvestmentFundID, FundID) ReinvestmentFundID,
										--FCIS_12.4.0.0.0$HSBCHK_R12:: Praveena:: Added for UH Pref Re-invest Fund:: 31-Jan-2020:: Ends
										100 SplitPercentage,
										ipAppDate RuleEffectiveDate,
										LatestRule,
										Auth_Stat,
										IDSEntityType,
										IDSEntityID,
										PolicyNumber,
										ProductID,
										ipAppDate,
										NULL PaymentCurrency
								FROM	IncomeDistributionSetupTbl
								WHERE 	IDSEntityID			= ipUnitHolderID
								AND		FundID				= EachRec.FundID
								AND		IDSEntityType		= 'U'
								AND		RuleEffectiveDate	= ipAppDate -- taking current record
								AND		LatestRule			<> 0;
							END IF;
							--FCIS_12.4.0.0.0$HSBCHK_R12 :: Sathiss :: Reinvestment Pref Fund :: 22-Jan-2020 :: End
							-- updating latest rule to 0 for the existing rule effective date
							UPDATE	IncomeDistributionSetupTbl
							SET		LatestRule			= 0
							WHERE 	IDSEntityID			= ipUnitHolderID
							AND		FundID				= EachRec.FundID
							AND		IDSEntityType		= 'U'
							AND		RuleEffectiveDate	= EachRec.RuleEffectiveDate;
	
							UPDATE	IncomeDistributnStupTbl_Custom
							SET		LatestRule			= 0
							WHERE 	IDSEntityID			= ipUnitHolderID
							AND		FundID				= EachRec.FundID
							AND		IDSEntityType		= 'U'
							AND		RuleEffectiveDate	= EachRec.RuleEffectiveDate;
	
							UPDATE	ReinvestmentSetupTbl
							SET		LatestRule			= 0
							WHERE 	IDSEntityID			= ipUnitHolderID
							AND		FundID				= EachRec.FundID
							AND		IDSEntityType		= 'U'
							AND		RuleEffectiveDate	= EachRec.RuleEffectiveDate;
						--FCIS_14.5.0.0.0$HSBCHK_Sprint6.6 :: GLOBALTA-15210 ::M S POOJA YADAV :: 1-AUG-2022 :: Starts
						END IF;
						--FCIS_14.5.0.0.0$HSBCHK_Sprint6.6 :: GLOBALTA-15210 ::M S POOJA YADAV :: 1-AUG-2022 :: Ends
					END IF;
				END IF;
				
				INSERT INTO AutoCreateUHIDSLogTbl_Custom
				(	
					UnitholderID,
					ErrorCode,
					ErrorMessage,
					FundID,
					ProcessedDate					
				)
				VALUES 
				(
					ipUnitHolderID,
					'I-SUCCESS',
					'UH IDS is updated',
					EachRec.FundID,
					ipAppDate
				);
			EXCEPTION
				WHEN FetchNext THEN
					pkgError.ErrorCode 		:= 'E-CURRENCYBANKDETL';
					pkgError.Description 	:= 'Bank details are not maintained for the currency ' || EachRec.FundBaseCurrency;
					INSERT INTO AutoCreateUHIDSLogTbl_Custom
					(	
						UnitholderID,
						ErrorCode,
						ErrorMessage,
						FundID,
						ProcessedDate					
					)
					VALUES 
					(
						ipUnitHolderID,
						pkgError.ErrorCode,
						pkgError.Description,
						EachRec.FundID,
						ipAppDate
					);
			END;
		END LOOP;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: Start
			--NULL;  -- Dbg ('IDS preference is not maintained');
			Dbg('NO_DATA_FOUND');
			--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: End
	END;
	
	pkgError 		:= NULL;
	t_UHBankDetails := NULL;
EXCEPTION
	WHEN OTHERS THEN
		ROLLBACK TO IDSSavePoint;
		Dbg ('Err : ' || SQLERRM);
		Dbg ('Line : ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
		pkgError.ErrorCode   := 'E-SQLERR';
		pkgError.Description := SUBSTR (SQLERRM, 1, 140);
		spInsertResultTbl
		(
			pkgError.ErrorCode,
			NULL,
			pkgError.Description,
			'spAutoUpdUHIDS_DivPref_Custom',
			sfGenKeystring,
			20004
		);
		pkgError 		:= NULL;
		t_UHBankDetails := NULL;
END spAutoUpdUHIDS_DivPref_Custom;
/
