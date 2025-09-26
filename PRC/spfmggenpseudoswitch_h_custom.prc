CREATE OR REPLACE PROCEDURE spFMGGenPseudoSwitch_h_Custom
(
 ipKeyString IN spResultTbl.KeyString%TYPE,
 ipModuleID  IN ConsolidatedTxnTbl.ModuleID%TYPE,
 ipAppDate   IN ConsolidatedTxnTbl.TransactionDate%TYPE
 --Girish, FCIS5.5 ITR2 SCF#51 30/Mar/2004 Start,
 --ipFundID          IN  ConsolidatedTxnTbl.FundID%TYPE
 ,
 ipFundID IN ConsolidatedTxnTbl.FundID%TYPE DEFAULT NULL
 --Girish, FCIS5.5 ITR2 SCF#51 30/Mar/2004 End
 --Prakash@FCIS6.3 - OMIA/IUT#18 - 13/05/2006 - Start
 ,
 ipTxnNum IN ConsolidatedTxnTbl.TransactionNumber%TYPE DEFAULT NULL
 --Prakash@FCIS6.3 - OMIA/IUT#18 - 13/05/2006 - End
 --AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/524 - 14-Oct-2004 - Start)
 ,
 ipGOOrNot       IN NUMBER DEFAULT NULL,
 ipNetAmtInFBCcy IN ConsolidatedTxnTbl.NetAmtInFBCcy%TYPE DEFAULT NULL
 --AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/524 - 14-Oct-2004 - End)
 --Prem@HSBC-FCIS6.5 UAT/1519 on 27-Mar-2008 Starts
 ,
 ipSourceEntityid IN ConsolidatedTxnTbl.SourceEntityID%TYPE := NULL
 --Prem@HSBC-FCIS6.5 UAT/1519 on 27-Mar-2008 Ends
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
    **  Copyright © 1995 - 2020 Oracle Financial Services Software Limited.
    **
    ****************************************************************************
    ** File Name            : spFmgGenPseudoSwitch_h_Custom.sql
    ** Procedure Name       : spFmgGenPseudoSwitch_h_Custom
    **
    ** Description          :
    **
    ** Written by           : Pankaj Kumar Gupta
    ** Date of creation     : 16/02/2004
    **

    **Last Modified By      : Shirish H
    **Last modified on      : 18/12/2004
    **Reason                : FCIS5.10 AFS Specific Pseudo Switch Details related changes


    **Last Modified By      : Gothandaraman N
    **Last modified on      : 21-12-2004
    **Reason                : UnSettled Trade Changes - FCIS 5.10 - 9NT268
                          During UnSettled Pseudo Switch Redemption Txns If the Unitholder
                          doesnt have an account for the Fund Base Currency(Fund Used FOR Redemption),
                          FOR the corresponding Subscription Txn the Payment Mode/Payment
                          Status should go as Transfer/Incomplete respy.
    **Last Modified By      : Nagaraju N
    **Last modified on      : 23-01-2005
    **Reason                : FCIS 5.10 - ITR1 SCF#35

    **Last Modified By      : Soujanya B
    **Last modified on      : 23-MAR-2006
    **Reason                : FCIS 6.3 9NT418 :OMIA/PWT/006
    **  Last Modified By    : Raman
    **  Last modified on    : 11-06-2006
    **  Reason              : FCIS6.3-Added Additional Payment Details Column for TxnSettlementTbl-ITR1-SCF#267
    **  Last Modified By    : Raman
    **  Last modified on    : 19-june-2006
    **  Reason              : FCIS 6.3 9NT418 :: HSBC Changes ITR1, SCF#373

    ** Last Modified By     : Nagarajan P
    ** Last modified on     : 18 Aug 2006
    ** Reason               : FCIS 6.4 SICREDI/PWT-UT/022
    ** Last Modified By     : Nagarajan P
    ** Last modified on     : 25 Aug 2006
    ** Reason               : SICREDI/PWT-UT/020

    ** Last Modified By     : Shirish H
    ** Last modified on     : 21/02/2007
    ** Reason               : FCIS6.5 ITR2 SCF#34

    ** Last Modified By     : Ajay Raina
    ** Last modified on     : 12/07/2012
    ** Reason               : FCIS 6.5.0.19.0HSBCHK-CRF2599

    ** Last Modified By     : Salonee Madan
    ** Last modified on     : 20-Mar-2016
    ** Reason               : FCIS_12.1.0.0.0$HSBCHK_R1 - HSBC Migration
    ** Search String        : FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch
    ****************************************************************************/
	--Ashok introduced this parameter in order to restrict PseudoSwitch Generation for few AMCs
	--Ashok@HSBC FCIS6.5 UAT/2053 Start - 07-Jul-2009
	tRestrictedAMCs PARAMSTBL.PARAMTEXT%TYPE;
	--Ashok@HSBC FCIS6.5 UAT/2053 End - 07-Jul-2009
	--FCIS R7 - #ITR-165 - Vibha Start
	p_Action_Date       CorporateActionsUHSuccessTbl.ActionDate%TYPE;
	tTransactionCurrency	VARCHAR2(5);
	tHoldingUnitsInTBC		VARCHAR2(5);
	--FCIS_12.3.0.0.0$HSBCHK_R15 :: Shruti :: Average Cost ::01-Jun-2020 :: Starts
	--Harish@UAT/1229 Changes 10-SEP-20 Starts
	--Merger IN transaction is not generated due to precision issue. Declared the correct variable data type in PSIN generation package.
	--tExchangeRateApplied	VARCHAR2(5);
	--tExchangeRateStatus		VARCHAR2(5);	
	tExchangeRateApplied	EXCHANGERATETBL.BUYRATE%TYPE;
	tExchangeRateStatus		CONSOLIDATEDTXNTBL.EXCHANGERATESTATUS%TYPE;	
	--Harish@UAT/1229 Changes 10-SEP-20 Ends
	tFxDealDate				ConsolidatedTxnTbl.FxDealDate%Type;
	--FCIS_12.3.0.0.0$HSBCHK_R15 :: Shruti :: Average Cost ::01-Jun-2020 :: Ends
	--Chandrakanth@UAT/1113 Changes 20-JUL-20 Starts
	pkBSHKSPECIFIC				Clientctryamctbl_custom.FunctionApplicable%Type; 
	tAMCID				 		Funddemographicstbl.AMCID%Type;
	tTxnCurrency				ConsolidatedTxnTbl.TransactionCurrency%Type;
	--Chandrakanth@UAT/1113 Changes 20-JUL-20 Ends
	--Chandrakanth@UAT/1141 Changes 29-JUL-20 Starts
	tSubPaymentMode			VARCHAR2(5);
	--Chandrakanth@UAT/1141 Changes 29-JUL-20 ends
	--FCIS R7 - #ITR-165 - Vibha End
	--maintained at ParamsTbl
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	/*
    CURSOR c_PseudoSwitch IS
    --Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
    --Prathish@AFS-UAT5.5/524 - 14-Oct-2004 - Start
    --SELECT * FROM ConsolidatedTxnTbl a
    SELECT TransactionNumber,TransactionDate,AgentCode,BranchCode,FundID,UnitHolderID,
    ReferenceNumber,TransactionCurrency,PolicyNumber,ProductID,CIFNumber,
    SubscriptionFundID,  subscriptionpricebasis,frompricedate,
    settlementdate,  InternalRefCode,CampaignCode,RefType,TransactionType,
    SettlementAmtInFBCcy
    --Start FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR2 SFR#10
    ,a.TransactionMode
    ,a.PercentApplied
    --End FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR2 SFR#10
    ,a.CommunicationMode    --Vazeem@HSBC FCIS6.5 UAT/2509

    --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
    ,PriceCurrency,SettlementAmtInPRCcy
    --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
    FROM ConsolidatedTxnTbl a
    --Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
    WHERE a.FundID = NVL(ipFundID, a.FundID)  AND
    --Hari@Blore GL Enhancements 16/01/2006 Start
    --a.TransactionType = '03' AND RefType = 'PS'
    a.TransactionType = '03' AND RefType in ('PS','LS')
    --Hari@Blore GL Enhancements 16/01/2006 End
    --Soujanya FCIS 6.3 OMIA GAP OMIA/PWT/006 START 17/APR/2006
    --Start Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
    --Prathish@AFS- UAT5.5/151 - 10-Jun-2004 - Start
    --AND a.settlementdate <= ipAppDate
    AND a.DateAlloted <= ipAppDate
    --AFS Retro Hari@Blore 28/11/2005(Prathish@AFS- UAT5.5/151 - 10-Jun-2004 - End)
    --End Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
    --Soujanya FCIS 6.3 OMIA GAP OMIA/PWT/006 END 17/APR/2006
    AND a.DateAlloted IS NOT NULL AND a.oldtransactionnumber IS NULL
    --Added by Mohith on 1/1/2005 IUT changes for unsettled trades
    AND a.SubscriptionFundID IS NOT NULL
    --Added by Mohith on 1/1/2005 IUT changes for unsettled trades
    AND NOT EXISTS (SELECT 1 FROM ConsolidatedTxnTbl b WHERE b.ReferenceNumber = a.TransactionNumber
                    --Hari@Blore GL Enhancements 16/01/2006 Start
                    --AND b.TransactionType = '02' AND b.RefType = 'PS'
                    AND b.TransactionType = '02' AND b.RefType = a.RefType
                    --Hari@Blore GL Enhancements 16/01/2006 End
    --Prakash@FCIS6.3 - OMIA/IUT#18 - 13/05/2006 - Start
                    )
    --Vipul@Hsbc FCIS6.5 PROD/2483 On 12-Jul-2010 Start
    AND NOT EXISTS (SELECT 1 FROM unauthconsolidatedtxntbl b WHERE b.ReferenceNumber = a.TransactionNumber
                    AND b.TransactionType = '02' AND b.RefType = a.RefType
                    )
    --Vipul@Hsbc FCIS6.5 PROD/2483 On 12-Jul-2010 End
    AND a.TransactionNumber = NVL(ipTxnNum,a.TransactionNumber)
    --Prem@HSBC-FCIS6.5 UAT/1519 on 27-Mar-2008 Starts
    AND A.SOURCEENTITYID    = NVL(ipSourceEntityid,A.SOURCEENTITYID)
    --Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
    --Ashok@HSBC FCIS6.5 UAT/2053 Start - 07-Jul-2009
    AND INSTR(tRestrictedAMCs,a.SOURCEENTITYID) = 0
    --Ashok@HSBC FCIS6.5 UAT/2053 End  - 07-Jul-2009
    UNION
    SELECT keystring AS TransactionNumber, TransactionDate, AgentCode, BranchCode, FundID, UnitHolderID
       ,ReferenceNumber, TransactionCurrency, PolicyNumber, ProductID, CIFNumber
       ,SubscriptionFundID, subscriptionpricebasis,frompricedate
       ,settlementdate,NULL,NULL,RefType,TransactionType,NVL(ipnetamtinfbccy, 0) AS SettlementAmtInFBCcy
    --Start FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR2 SFR#10
    ,TransactionMode
    ,PercentApplied
    --End FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR2 SFR#10
    ,T.CommunicationMode        --Vazeem@HSBC FCIS6.5 UAT/2509

    --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
    ,PriceCurrency,SettlementAmtInPRCcy
    --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
    FROM CONSOLIDATEDTXNTEMPTBL T
    WHERE KeyString = ipTxnNum
    --Ashok@HSBC FCIS6.5 UAT/2053 Start - 07-Jul-2009
    AND INSTR(tRestrictedAMCs,T.SOURCEENTITYID) = 0
    --Ashok@HSBC FCIS6.5 UAT/2053 End - 07-Jul-2009
    UNION
    SELECT TransactionNumber, TransactionDate, AgentCode, BranchCode, FundID, UnitHolderID
       , ReferenceNumber, TransactionCurrency, PolicyNumber, ProductID, CIFNumber
       , SubscriptionFundID, subscriptionpricebasis,frompricedate
       , settlementdate,InternalRefCode,CampaignCode,RefType,TransactionType,ipnetamtinfbccy AS SettlementAmtInFBCcy
    --Start FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR2 SFR#10
    ,TransactionMode
    ,PercentApplied
    --End FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR2 SFR#10
    ,C.CommunicationMode        --Vazeem@HSBC FCIS6.5 UAT/2509

    --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
    ,PriceCurrency,SettlementAmtInPRCcy
    --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
    FROM ConsolidatedTxnTbl C
    WHERE TransactionNumber = ipTxnNum
    --Ashok@HSBC FCIS6.5 UAT/2053 Start - 07-Jul-2009
    AND INSTR(tRestrictedAMCs,C.SOURCEENTITYID) = 0;
    --Ashok@HSBC FCIS6.5 UAT/2053 End - 07-Jul-2009
    --Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
    */
	CURSOR c_PseudoSwitch IS
	--Harish@UAT/988 Changes 13-MAY-20 Starts
	--Adding index hints to force the optimizer to run under the best possible execution plan.
		--SELECT a.TransactionNumber,
		SELECT /*+ INDEX (a CONSOLIDATEDTXNTBLIDX8) INDEX (d CONSOLIDATEDTXNTBL_CUSTOM_PK) INDEX (a AUTHTXNTBL_PK_TXNNO)*/ a.TransactionNumber,
	--Harish@UAT/988 Changes 13-MAY-20 Ends		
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
			   d.OverrideSwitchInPriceDate	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1440/1530/1541/1547 :: Salonee :: 28-Jul-2016
			   ,d.UnitType  --Nagaraju B :: FCIS_12.4.0.0.0$HSBCHK_R5 :: Parking money :: On : 09-Dec-17
			   ,a.ModuleID --Tarun@HSBC UAT/381 Changes 05-Jul-2018
			    ,a.UnitsApplied /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018*/
			   --FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes starts
			   ,d.TeamCode
			   --FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes ends
			   ,a.orderreceiveddate --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint16: UKTA-9234 :: Bikrant Amrit :: 12-June-2019
			   ,a.orderreceivedtime --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint16: UKTA-9234 :: Bikrant Amrit :: 12-June-2019
			   ,d.classify_inflow_money --FCIS_12.4.0.0.0$HSBCHK_R16- Mahalakshmi B :: Transaction :: changes ends
			   ,a.ORDERRECDTIMEZONE--FCIS_12.4.0.0.0$HSBCHK_R18 :: Aditi Sisodia :: FCIS14.4 Upgrade :: 13-Oct-2020 ::
			   --Pranath@UAT/1238 Changes 14-SEP-20 Starts
			   ,a.settlementamtintxnccy
			   --Pranath@UAT/1238 Changes 14-SEP-20 Ends
		  FROM ConsolidatedTxnTbl a, ConsolidatedTxnTbl_Custom d
		 --Harish@UAT/988 Changes 13-MAY-20 Starts
		 --Removing the outer join since the count of records is expected to be the same between these tables.
		 --WHERE a.TransactionNumber = d.TransactionNumber(+)
		 WHERE a.TransactionNumber = d.TransactionNumber
		  --Harish@UAT/988 Changes 13-MAY-20 Ends
		   AND a.FundID = NVL(ipFundID, a.FundID)
		   AND a.TransactionType = '03'
			--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint19 :: GLOBALTA-1492 :: Sahana :: 10-Mar-2021:Starts
			--This code is added to filter the generation of PseduoSwitch Transactions based on SegmentID.
			AND(
				(PKGGLOBAL.GTAENABLED = 0) 
				OR  
				(PKGGLOBAL.SEGMENTID = 'FMG'
				OR
			    (PKGGLOBAL.GTAENABLED = 1 AND A.FUNDID IN (SELECT FUNDID
															FROM FUNDPREFERENCEHDRTBL
															WHERE ONCE_AUTH = 'Y'
															AND RECORD_STAT = 'O'
															AND NVL(SEGMENTID,'FMG') = PKGGLOBAL.SEGMENTID))))
			--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint19 :: GLOBALTA-1492 :: Sahana ::10-Mar-2021:Ends
		  --FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Starts
		   --AND a.RefType IN ('PS', 'LS')
		   AND a.RefType IN ('PS', 'LS', 'RP','44')
		   --FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Ends
		   --AND a.DateAlloted <= ipAppDate
		   AND AllotedFlag = 'Y'
		   AND (
				(A.DateAlloted <= ipAppDate AND EXISTS
					(SELECT 1
						FROM FundPreferenceHdrTbl
					   WHERE FundID = NVL(ipFundID, A.FundID)
						 AND SwitchInGenAt = 'A')
				)
				OR
			   (A.SettlementDate <= ipAppDate AND EXISTS
					(SELECT 1
						FROM FundPreferenceHdrTbl
					   WHERE FundID = NVL(ipFundID, A.FundID)
						 AND SwitchInGenAt = 'S')
			   )
			  )
		   --AND a.DateAlloted IS NOT NULL
		   AND a.OldTransactionNumber IS NULL
		   AND a.SubscriptionFundID IS NOT NULL
		--Harish@UAT/988 Changes 13-MAY-20 Starts
		--Adding index hints to force the optimizer to run under the best possible execution plan.
		 --AND NOT EXISTS (SELECT 1
		   AND NOT EXISTS (SELECT /*+ INDEX (b CONSOLIDATEDTXNIDX4)*/ 1
		--Harish@UAT/988 Changes 13-MAY-20 Ends			   
				  FROM ConsolidatedTxnTbl b
				 WHERE b.ReferenceNumber = a.TransactionNumber
				   AND b.TransactionType = '02'
				   AND b.RefType = a.RefType
				   --AND b.Record_Stat = 'O'
				   --AND b.Once_Auth = 'Y'
				   )
		   /*
		   AND NOT EXISTS (SELECT 1
				  FROM ConsolidatedTxnTbl b
				 WHERE b.ReferenceNumber = a.TransactionNumber
				   AND b.TransactionType = '02'
				   AND b.RefType = a.RefType
				   AND b.Auth_Stat = 'U'
				   AND b.Once_Auth = 'N')
		   */
		   AND a.TransactionNumber = NVL(ipTxnNum, a.TransactionNumber)
		   AND A.SourceEntityID = NVL(ipSourceEntityid, A.SourceEntityID)
		   --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: #681 :: Ajay Varma R :: 22-June-2016 Start
		   --AND INSTR(tRestrictedAMCs, a.SourceEntityID) = 0
		   AND INSTR(Nvl(tRestrictedAMCs,'~'), a.SourceEntityID) = 0
		   --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: #681 :: Ajay Varma R :: 22-June-2016 End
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
			   'N' AS OverrideSwitchInPriceDate		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1440/1530/1541/1547 :: Salonee :: 28-Jul-2016
			   ,Null --Nagaraju B :: FCIS_12.4.0.0.0$HSBCHK_R5 :: Parking money :: On : 09-Dec-17
			   ,t.ModuleID --Tarun@HSBC UAT/381 Changes 05-Jul-2018
	                   ,NULL /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018*/
			   --FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes starts
			   ,NULL
			   --FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes ends
			   ,t.orderreceiveddate --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint16: UKTA-9234 :: Bikrant Amrit :: 12-June-2019
			   ,t.orderreceivedtime --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint16: UKTA-9234 :: Bikrant Amrit :: 12-June-2019
			   ,NULL
			   ,t.ORDERRECDTIMEZONE--FCIS_12.4.0.0.0$HSBCHK_R18 :: Aditi Sisodia :: FCIS14.4 Upgrade :: 13-Oct-2020 ::
			   --Pranath@UAT/1238 Changes 14-SEP-20 Starts
			   ,t.settlementamtintxnccy
			   --Pranath@UAT/1238 Changes 14-SEP-20 Ends
			   FROM ConsolidatedTxnTempTbl t
			WHERE t.KeyString = ipTxnNum
			--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint19 :: GLOBALTA-1492 :: Sahana :: 10-Mar-2021:Starts
			--This code is added to filter the generation of PseduoSwitch Transactions based on SegmentID.
			AND(
				(PKGGLOBAL.GTAENABLED = 0) 
				OR  
				(PKGGLOBAL.SEGMENTID = 'FMG'
				OR
			    (PKGGLOBAL.GTAENABLED = 1 AND T.FUNDID IN (SELECT FUNDID
															FROM FUNDPREFERENCEHDRTBL
															WHERE ONCE_AUTH = 'Y'
															AND RECORD_STAT = 'O'
															AND NVL(SEGMENTID,'FMG') = PKGGLOBAL.SEGMENTID))))
			--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint19 :: GLOBALTA-1492 :: Sahana :: 10-Mar-2021:Ends
		   --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: #681 :: Ajay Varma R :: 22-June-2016 Start
		   --AND INSTR(tRestrictedAMCs, t.SourceEntityID) = 0
		   AND INSTR(Nvl(tRestrictedAMCs,'~'), t.SourceEntityID) = 0
		   --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: #681 :: Ajay Varma R :: 22-June-2016 End
		UNION
		--Harish@UAT/988 Changes 13-MAY-20 Starts
		--Adding index hints to force the optimizer to run under the best possible execution plan.
		 --SELECT c.TransactionNumber,
		   SELECT /*+ INDEX (c AUTHTXNTBL_PK_TXNNO)*/ c.TransactionNumber,
		--Harish@UAT/988 Changes 13-MAY-20 Ends		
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
			   e.OverrideSwitchInPriceDate		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1440/1530/1541/1547 :: Salonee :: 28-Jul-2016
			   ,e.UnitType --Nagaraju B :: FCIS_12.4.0.0.0$HSBCHK_R5 :: Parking money :: On : 09-Dec-17
			   ,c.ModuleID --Tarun@HSBC UAT/381 Changes 05-Jul-2018
                           	,NULL /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018*/
			   --FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes starts
			   ,NULL
			   --FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes ends
			   ,c.orderreceiveddate --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint16: UKTA-9234 :: Bikrant Amrit :: 12-June-2019
			   ,c.orderreceivedtime --FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint16: UKTA-9234 :: Bikrant Amrit :: 12-June-2019
			   ,e.classify_inflow_money
			   ,c.ORDERRECDTIMEZONE--FCIS_12.4.0.0.0$HSBCHK_R18 :: Aditi Sisodia :: FCIS14.4 Upgrade :: 13-Oct-2020 ::
			    --Pranath@UAT/1238 Changes 14-SEP-20 Starts
			   ,c.settlementamtintxnccy
			   --Pranath@UAT/1238 Changes 14-SEP-20 Ends
		  FROM ConsolidatedTxnTbl c, ConsolidatedTxnTbl_Custom e
		 --Harish@UAT/988 Changes 13-MAY-20 Starts
		 --Removing the outer join since the count of records is expected to be the same between these tables.
		 --WHERE c.TransactionNumber = e.TransactionNumber(+)
		   WHERE c.TransactionNumber = e.TransactionNumber
		  --Harish@UAT/988 Changes 13-MAY-20 Ends		  		 
		   AND c.TransactionNumber = ipTxnNum
			--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint19 :: GLOBALTA-1492 :: Sahana :: 10-Mar-2021:Starts
			--This code is added to filter the generation of PseduoSwitch Transactions based on SegmentID.
			AND(
				(PKGGLOBAL.GTAENABLED = 0) 
				OR  
				(PKGGLOBAL.SEGMENTID = 'FMG'
				OR
			    (PKGGLOBAL.GTAENABLED = 1 AND C.FUNDID IN (SELECT FUNDID
															FROM FUNDPREFERENCEHDRTBL
															WHERE ONCE_AUTH = 'Y'
															AND RECORD_STAT = 'O'
															AND NVL(SEGMENTID,'FMG') = PKGGLOBAL.SEGMENTID))))
			--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint19 :: GLOBALTA-1492 :: Sahana :: 10-Mar-2021:Ends	   
		   --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: #681 :: Ajay Varma R :: 22-June-2016 Start
		   --AND INSTR(tRestrictedAMCs, c.SourceEntityID) = 0;
		   AND INSTR(Nvl(tRestrictedAMCs,'~'), c.SourceEntityID) = 0;
		   --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: #681 :: Ajay Varma R :: 22-June-2016 End
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End

	--Prem@HSBC-FCIS6.5 UAT/1519 on 27-Mar-2008 Ends
	--Prakash@FCIS6.3 - OMIA/IUT#18 - 13/05/2006 - End
	tTxnNumber ConsolidatedTxnTbl.TransactionNumber%TYPE; --Vazeem@HSBC Added during 6.5 Retro

	--Shirish   18/12/2004 FCIS5.10 AFS Specific Pseudo Switch Details related changes Start
	CURSOR c_Pseudosub(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE, p_ReferenceNumber IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
		SELECT *
		  FROM PseudoSwitchDetailsTbl
		 WHERE FundID = p_FundID
		   AND ReferenceNumber = p_ReferenceNumber;
	--Shirish   18/12/2004 FCIS5.10 AFS Specific Pseudo Switch Details related changes End
	--AFS Retro Hari@Blore 28/11/2005(Anil@AFS-UAT5.10/57 on 28-Apr-2005 Start >>)
	CURSOR c_PseudoLoadOverrideInfo(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE, p_ReferenceNumber IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	--SELECT * FROM PseudoswitchLoadOverrideTbl
	--TEMP CHECK PRANATH
		SELECT DISTINCT *
		  FROM PseudoSwitchDetailsTbl_Lovd
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		 WHERE FundID = p_FundID
			  --Vipul@Hsbc PROD/4451 On 26-Sep-2013 Start
			  --AND ReferenceNumber = p_ReferenceNumber;
		   AND ReferenceNumber = p_ReferenceNumber
		 ORDER BY ChangeValue;
	--Vipul@Hsbc PROD/4451 On 26-Sep-2013 End

	CURSOR c_PseudoLoadDerOverrideInfo(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE, p_ReferenceNumber IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	--SELECT * FROM PseudoswitchDerLoadOverrideTbl
	--TEMP CHECK PRANATH
		SELECT DISTINCT *
		  FROM PseudoSwitchDetailsTbl_DerLovd
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		 WHERE FundID = p_FundID
		   AND ReferenceNumber = p_ReferenceNumber;
	--AFS Retro Hari@Blore 28/11/2005(Anil@AFS-UAT5.10/57 on 28-Apr-2005 End  <<)

	CURSOR c_TxnCurrency(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE) IS
		SELECT FundBaseCurrency
		  FROM FundDemoGraphicsTbl
		 WHERE FundID = p_FundID
			  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
			  --AND authtype = 'A'
		   AND Auth_Stat = 'A'
			  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		   AND LatestRule <> 0;

	--Gothandaraman Starts Changes on 17-12-2004 FOR FCIS5.10-9NT268 - UnSettled Trades
	CURSOR cur_TxnProcessingRules(FundID_In IN ConsolidatedTxnTbl.FundID%TYPE) IS
		SELECT a.LinkToUnSettledInflows
		  FROM TxnProcessingRulesTbl a, FundDemoGraphicsTbl b
		 WHERE a.FundID = FundID_In
			  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
			  --AND a.Authtype              = 'A'
		   AND b.Auth_Stat = 'A'
			  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		   AND a.TransactionType = '03'
		   AND b.LatestRule <> 0
		   AND a.RuleEffectiveDate = b.RuleEffectiveDate
			  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
			  --AND a.Authtype              = b.Authtype
		   AND b.Record_Stat = 'O'
		   AND b.Once_Auth = 'Y'
			  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		   AND a.FundID = b.FundID;

	CURSOR cur_TxnSettled(TransactionNumber_In IN ConsolidatedTxnTbl.TransactionNumber%TYPE, Fundid_In IN ConsolidatedTxnTbl.FundID%TYPE, Unitholderid_In IN ConsolidatedTxnTbl.UnitHolderID%TYPE) IS
		SELECT Settled
		  FROM UHBalLedgerTbl
		 WHERE TransactionNumber = TransactionNumber_In
		   AND FundID = Fundid_In
		   AND UnitHolderID = Unitholderid_In;
	--Gothandaraman Ends Changes on 17-12-2004 FOR FCIS5.10-9NT268 - UnSettled Trades

	--Soujanya FCIS 6.3 OMIA GAP OMIA/PWT/006 START 17/APR/2006
	--Start Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
	/*
    CURSOR C_PseudoSwitchLagDet(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE
                      ,p_TxnDate IN ConsolidatedTxnTbl.TransactionDate%TYPE
                      ,p_Txntype IN ConsolidatedTxnTbl.TransactionType%TYPE)
    IS
    SELECT pseudoswitchlagCalendarbasis,pseudoswitchlag,ruleeffectivedate
    FROM    TxnProcessingRulestbl
    WHERE   FundID          =   p_FundID
    AND     Ruleeffectivedate =(SELECT Max(Ruleeffectivedate) FROM FundDemoGraphicsTbl
                      WHERE FundID=p_FundID
                      AND Ruleeffectivedate<=p_TxnDate)
    AND     Authtype='A'
    AND     TransactionType =   p_Txntype;

    CURSOR c_GetEntityid(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE
               ,p_RuleEffectiveDate IN FundDemoGraphicsTbl.Ruleeffectivedate%TYPE)
    IS
    SELECT AMCID FROM FundDemoGraphicsTbl
    WHERE FundID            =p_FundID
    AND Ruleeffectivedate   =p_RuleEffectiveDate
    AND AuthType            ='A';
    */
	--End Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
	--Soujanya FCIS 6.3 OMIA GAP OMIA/PWT/006 END 17/APR/2006
	--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
	tAFSSpecific ClientCtryTbl.FunctionApplicable%TYPE; --Prathish@AFS-LIVE5.10/234-CR42 - 13-Sep-2005
	--Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<

	-- Start Sathiss  FCIS7.1, HSBC-GTAP 3.2, IUT, 16-May-2007
	CURSOR cur_TxnDetails(TransactionNumber_In IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
		SELECT * FROM TxnDetailsTbl WHERE TransactionNumber = TransactionNumber_In;
	-- End Sathiss  FCIS7.1, HSBC-GTAP 3.2, IUT, 16-May-2007
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	--tconsolidatedtxntblrec ConsolidatedTxnTbl%ROWTYPE;
	--"tconsolidatedtxntblrec" is replaced by "l_utdtxn04.v_consolidatedtxntbl"
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
	tblnRoundTruncate BOOLEAN := TRUE;

	--Start FC v IS6.5.0.0.HSBCHK.4.0 ITR1 SFR#26
	--Start FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR2 SFR#10
	CURSOR cur_MMFFund(p_FundID IN ConsolidatedTxnTbl.FundID%TYPE) IS
		SELECT MMFFund
		  FROM FundDemoGraphicsTbl a, GeneralOperatingRulesTbl b, IncomeDistributionRuleTbl c
		 WHERE a.FundID = p_FundID
		   AND a.LatestRule <> 0
		   AND b.FundID = a.FundID
			  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
			  /*
              AND     a.AuthType                 = 'A'
              AND     b.AuthType                 = 'A'
              */
		   AND a.Record_Stat = 'O'
		   AND a.Once_Auth = 'Y'
			  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		   AND b.RuleEffectiveDate = a.RuleEffectiveDate
		   AND c.FundID = a.FundID
		   AND c.RuleEffectiveDate = a.RuleEffectiveDate
			  --AND     c.AuthType                 = 'A'                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
		   AND c.PayDividendDuringRed = 2;
	--End FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR2 SFR#10

	tMMFFund      GeneralOperatingRulesTbl.MMFFund%TYPE;
	tRedConfCount PLS_INTEGER;
	--End FC v IS6.5.0.0.HSBCHK.4.0 ITR1 SFR#26

	tFromFundBaseCcy       CurrencyTbl.currencycode%TYPE;
	tToFundBaseCcy         CurrencyTbl.currencycode%TYPE;
	tstrRateType           VARCHAR2(1);
	tstrBuySRCSerialNo     ExchangeRateTbl.SerialNumber%TYPE;
	tstrSellSRCSerialNo    ExchangeRateTbl.SerialNumber%TYPE;
	tstrDerivedSRCSerialNo ExchangeRateTbl.SerialNumber%TYPE;

	tstrErrorProc spResultTbl.ProcedureName%TYPE;

	tUHBankDetailsRec UHBankDetailsTbl%ROWTYPE;
	pCount            NUMBER := 0;

	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	--tTxnIntermediaryRecord                 pkgAuthorise.TxnIntermediaryRecord;
	--"tTxnIntermediaryRecord" will be replaced by "l_utdtxn04.v_txnintermediarytbl"
	--commenting below as not used and pkgAuthorize not defined
	--tbltxncerdet                           pkgauthorise.txncertdetailsrecord;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End

	tClearingTblRec ClearingTbl%ROWTYPE;

	pkCount            NUMBER := 0;
	tTxnInErrorCounter NUMBER := 0;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	--commenting below as not used and pkgAuthorize not defined
	/*
    tbltxncert                              pkgauthorise.txncertrecord;
    tbldelivery                             pkgauthorise.txndeliveryrecord;
    */
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End

	tholiday          NUMBER := 0;
	tpreviousworkdate DATE;
	tnextworkdate     DATE;

	--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS- UAT5.5/151 - 10-Jun-2004 - Start)
	tTransactionDate         DATE;
	tDistributorInstallation NUMBER;
	tUHAccountType           UnitholderInfoTbl.UHAccountType%TYPE;
	--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS- UAT5.5/151 - 10-Jun-2004 - End)

	opErrorCode   Spresulttbl.ErrorCode%TYPE := NULL;
	opErrorNumber Spresulttbl.ErrorNumber%TYPE := NULL;
	opErrorMsg    Spresulttbl.Description%TYPE := NULL;
	opErrorTable  Spresulttbl.TableName%TYPE := NULL;
	--FCIS_12.4.0.0.0$HSBCHK_R13 - Keerthi :: RIS Load Override:: 25-Feb-2020 :: changes starts
	tOverrideReturnValue			LoadOverrideSIDetTbl_Custom.OverrideReturnValue%TYPE;
	l_IdxOv							PLS_INTEGER;	
	--FCIS_12.4.0.0.0$HSBCHK_R13 - Keerthi :: RIS Load Override:: 25-Feb-2020 :: changes ends
	--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-LIVE5.7/644 - 28-Dec-2004 - Start)
	opErrorProc Spresulttbl.Procedurename%TYPE := NULL;
	--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-LIVE5.7/644 - 28-Dec-2004 - End)

	RetNext EXCEPTION;
	BODExcep EXCEPTION;
	--Kernel FCIS_12.4.0.6.6 Patchset Changes 22-Oct-2018 Start
	TXNCCYAMTEXCP EXCEPTION;
	--Kernel FCIS_12.4.0.6.6 Patchset Changes 22-Oct-2018 End

	tKeyString spResultTbl.KeyString%TYPE := ipKeyString;

	--Girish, FCIS 5.5 AFS/69, Transaction Cancellation enhancements, 22-Feb-2004, Start
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	/*
    tLoadOverrideRec                        pkgAuthorise.LoadOverrideRetValRec;
    tDerivedLoadOverrideRec                    pkgAuthorise.DerivedLoadOverrideRetValRec;
    --tDerivedLoadOverrideRec is not used any where
    */
	--"tLoadOverrideRec" is replaced by "l_utdtxn04.v_overridereturnvaluestbl"
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
	--Girish, FCIS 5.5 AFS/69, Transaction Cancellation enhancements, 22-Feb-2004, End

	--Gothandaraman Starts changes on 17-12-2004 FOR FCIS 5.10-9NT268 - UnSettled Trades
	tLinkedUnSettledInflow TxnProcessingRulesTbl.LinkToUnSettledInflows%TYPE;
	tTxnSettled            UHBalLedgerTbl.Settled%TYPE;
	--Gothandaraman Ends changes on 17-12-2004 FOR FCIS 5.10-9NT268 - UnSettled Trades

	--Shirish   18/12/2004 FCIS5.10 AFS Specific Pseudo Switch Details related changes Start
	pkgError SpResultTbl%ROWTYPE;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	--pkgLoadOverRideData                   pkgAuthorise.LoadOverrideRetValRec;
	--pkgLoadOverRideData will be replaced by l_utdtxn04.v_overridereturnvaluestbl
	l_utdtxn04        pkgTransactionBll.ty_TxnType;
	l_utdtxn04_Custom pkgTxnBll_Custom.ty_TxnType;
	--pkgDerivedLoadOverRideData pkgAuthorise.DerivedLoadOverrideRetValRec;
	--pkgDerivedLoadOverRideData will be replaced by l_utdtxn04.v_derivedoverrideretvaltbl
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
	--Shirish   18/12/2004 FCIS5.10 AFS Specific Pseudo Switch Details related changes End
	--Shirish   FCIS5.10 IUT Start
	tToCcyNoOfDec    CurrencyTbl.NoOfDecimals%TYPE;
	tToCcyRoundTrunc CurrencyTbl.RoundOffTruncate%TYPE;
	--Shirish   FCIS5.10 IUT End
	--Soujanya, FCIS 6.3 OMIA GAPS OMIA/PWT/006,05-APR-2006 Start
	--Start Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
	--tPrevworkingdate                        DATE;
	--tpseudoswitchlagCalendarbasis           Txnprocessingrulestbl.pseudoswitchlagCalendarbasis%TYPE;
	--tpseudoswitchlag                        Txnprocessingrulestbl.pseudoswitchlag%TYPE;
	truleeffectivedate Txnprocessingrulestbl.RuleEffectiveDate%TYPE;
	--tEntityType                             VARCHAR2(1);
	--tEntityId                               VARCHAR2(12);
	--LoopNext                                EXCEPTION;
	--End Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
	--Soujanya, FCIS 6.3 OMIA GAPS OMIA/PWT/006,05-APR-2006 End
	--Raman Starts Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
	--tTxnSettlementTbl                     pkgTransactionStructures.TxnSettlement_Rec;
	--FCIS6.3 HSBC Recording Bank Details Sushree on 10/05/2006
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	--tTxnSettlementTbl                     pkgSettlementProcess.TxnSettlement_Rec;
	--"tTxnSettlementTbl" will be replaced by "l_utdtxn04.v_txnsettlementtbl"
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
	--Sushree End
	tDraweeBankCode            TxnSettlementTbl.DraweeBankCode%TYPE := NULL;
	tTransferBranchCode        TxnSettlementTbl.TransferBranchCode%TYPE := NULL;
	tTransferAccountType       TxnSettlementTbl.TransferAccountType%TYPE := NULL;
	tTransferAccountNumber     TxnSettlementTbl.TransferAccountNumber%TYPE := NULL;
	tTransferAccountCurrency   TxnSettlementTbl.TransferAccountCurrency%TYPE := NULL;
	tTransferAccountHolderName TxnSettlementTbl.TransferAccountHolderName%TYPE := NULL;
	tPaymentType               TxnSettlementTbl.PaymentType%TYPE := NULL;
	tCount                     NUMBER(5) := 0;
	--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 Start)
	tAgentCode TxnIntermediaryTbl.EntityID%TYPE;
	--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
	--Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 End
	--Narmada @AFS-LIVE5.10/CR90(328) On 07/Apr/2006 Start  >>
	tPseudoSwitchDetailsTbl PseudoSwitchDetailsTbl%ROWTYPE;
	--Narmada @AFS-LIVE5.10/CR90(328) On 07/Apr/2006 End  <<
	--Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<

	--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 End)
	--Vazeem@HSBC FCIS6.1 UT#49 On 18-Feb-2006 Start
	tPseudoCmnPriceDt ClientCtryTbl.FunctionApplicable%TYPE;
	--Vazeem@HSBC FCIS6.1 UT#49 On 18-Feb-2006 End

	-- Nagarajan Starts Changes on 18 Aug 2006 FCIS 6.4 SICREDI/PWT-UT/022
	opGenOprRulesRec GeneralOperatingRulesTbl%ROWTYPE;
	-- Nagarajan Ends Changes on 18 Aug 2006 FCIS 6.4 SICREDI/PWT-UT/022
	-- Nagarajan Starts Changes on 25 Aug 2006 SICREDI/PWT-UT/020
	opTxnProcessingRules TxnProcessingRulesTbl%ROWTYPE;
	-- Nagarajan Ends Changes on 25 Aug 2006 SICREDI/PWT-UT/020

	--Jayalakshmi, Start Changes on 26-Oct-2006, FCIS6.4/ITR2/SICREDI/SCF#57
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	--the following not required as same can be replaced by "pkgTransactionBll.pkgTxnAddInfo"
	--tTxnAddInfoData pkgTransaction.TxnAddInfo_RecTyp;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
	--Jayalakshmi, End Changes on 26-Oct-2006, FCIS6.4/ITR2/SICREDI/SCF#57
	-- Start Sathiss  FCIS7.1, HSBC-GTAP 3.2, IUT, 16-May-2007
	-- End Sathiss  FCIS7.1, HSBC-GTAP 3.2, IUT, 16-May-2007
	--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
	--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
    --tDefaultSettlmentDet			FundAddinfotbl.Otherinfo1%type;
    tDefaultSettlmentDet			FundCustomInfoTbl_Custom.DefaultPaymentDetlSwitchOutFnd%TYPE;
    --FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: End
	tPaidDate            TxnSettlementTbl.PaidDate%TYPE;
	tSettlementDueDate   TxnSettlementTbl.SettlementDueDate%TYPE;
	tPaymentDate         TxnSettlementTbl.PaymentDate%TYPE;
	tAutoSettlement      TxnSettlementTbl.AutoSettlement%TYPE;
	--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008

	--Vijay HSBC Pseudo switch in Restricting DEFAULT DueDate on 11-06-2010 Statrs
	tAMHKSPECNODEFT ClientCtryTbl.FunctionApplicable%TYPE;
	--Vijay HSBC Pseudo switch in Restricting DEFAULT DueDate on 11-06-2010 Ends
	--Vazeem@HSBC FCIS6.5 UAT/2610 Start
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	/*
    tSwitchLag                                PseudoSwitchLagTbl.SwitchLag%TYPE := 0;
    tCalenderBasis                            PseudoSwitchLagTbl.CalenderBasis%TYPE;
    tPSLagOption                            PseudoSwitchLagTbl.PSLagOption%TYPE;
    */
	tSwitchLag     PseudoSwitchLagDetTbl.SwitchLag%TYPE := 0;
	tCalendarBasis PseudoSwitchLagDetTbl.CalendarBasis%TYPE;
	tDateDerivationBasic 	PseudoSwitchLagHdrTbl_Custom.DerivationIndicator%Type;
	tPSLagOption   PseudoSwitchLagDetTbl.PSLagOption%TYPE;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
	tHolidayentitytype   VARCHAR2(1);
	tHolidayentityId     EntityBaseTbl.EntityID%TYPE;
	tForwardPricing      SpecificFundPriceDateSetupTbl.ForwardPricing%TYPE;
	tPSInPriceAfterPsOut ClientCtryTbl.FunctionApplicable%TYPE;
	tPSOutPriceDate      DATE;
	tValidprice          VARCHAR2(1);
	--Vazeem@HSBC FCIS6.5 UAT/2610 End

	--Pankaj R5 START
	--Keerthi :: R13 SONAR Changes
	--commenting unused variable
	--tSettlementDate Date;
	--Pankaj R5 End


	--sushree FCIS6.5 Luxembourg Lot 2 FLEXCUBE V.IS 6.5.0.0.HSBCHK.8.0 start
	tCurrencyOfExpression ClientCtryTbl.FunctionApplicable%TYPE;
	tCOEEnabled           FundDemoGraphicsTbl.COEEnabled%TYPE;
	--Binoy@HSBC FCIS6.5 UAT/2835 Initialized
	tCOEApplied TxnDetailstbl.COEApplied%TYPE := 0;
	--sushree FCIS6.5 Luxembourg Lot 2 FLEXCUBE V.IS 6.5.0.0.HSBCHK.8.0 end
	--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
	tPriceCurrencyParam ClientCtryTbl.FunctionApplicable%TYPE := 0;
	--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
	--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
	pkTOBApplicable ClientCtryTbl.FunctionApplicable%TYPE := 0;
	--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business En
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #825 :: Salonee :: 22-Jul-2016 :: Start
	PKGCOUNT            DEFAULTSTBL.COMMITCOUNTER%TYPE := 0;
	PKGCOMMITCOUNTER    DEFAULTSTBL.COMMITCOUNTER%TYPE;
	TBLRESULT           BOOLEAN;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #825 :: Salonee :: 22-Jul-2016 :: End
	--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Starts
	BLNPOPAUTOSWITCHTBL			BOOLEAN := FALSE;
	TTOFUNDID 					SIMASTERTBL.TOFUNDID%TYPE;
	--Sriram@HSBC UAT/307 Changes 12-Feb-2018 STARTS
	TSWIBACKFUNDID				SIMASTERTBL.SWIBACKFUNDID%TYPE;
	TSWIBACKYIELDPERCENT		SIMASTERTBL.SWIBACKYIELDPERCENT%TYPE;
	--Sriram@HSBC UAT/307 Changes 12-Feb-2018 ENDS
	TLOOPVARIABLE				NUMBER := 0;
	TYPE TYP_AUTOSWITCHDETAILS IS TABLE OF AUTOSWITCHBACKTRANSACTIONTBL%ROWTYPE INDEX BY PLS_INTEGER;
	AUTOSWIBACKDETAILS TYP_AUTOSWITCHDETAILS;
	--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Ends
	CURSOR cur_Allocation(TransactionNumber_In IN ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
		SELECT PriceDate FROM AllocationTbl WHERE TransactionNumber = TransactionNumber_In;

	tPSLagDate ConsolidatedTxnTbl.FromPriceDate%TYPE := NULL;

	g_function_id VARCHAR2(20);
	g_source      VARCHAR2(30);
	PkgCommitFlag VARCHAR2(1) := 'Y';

	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #74 :: Javeed :: 17-Aug-2016 :: Start
	tErrorCode					SPRESULTTBL.ERRORCODE%TYPE;
	tErrorDesc      			SPRESULTTBL.DESCRIPTION%TYPE;
	opRestriction     			NUMBER;
	tTbl STR_TAB;
	tCountSplit Number;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #74 :: Javeed :: 17-Aug-2016 :: Start
	
		/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
	tBlnIsMergerTxn				BOOLEAN := FALSE;
	tMergerParentRatio			CorporateActionsDetailTbl.MergerParentRatio%TYPE;
	tMergerResultantRatio		CorporateActionsDetailTbl.MergerResultantRatio%TYPE;
	tUnitsApplied				ConsolidatedTxnTbl.UnitsApplied%TYPE;
	tNoOfDecimalsForUnits		TxnProcessingRulesTbl.NoOfDecimalsForUnits%TYPE;
	tRoundOffTruncate			TxnProcessingRulesTbl.RoundOffTruncateUnits%TYPE;
	tFundID						FundDemographicsTbl.FundID%TYPE := '~';
	tRemarks					ConsolidatedTxnTbl.Remarks%TYPE;
	/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
	tCommonDealingDate          ConsolidatedTxnTbl_Custom.CommonDealingDate%TYPE; --Manisha GO 
	
	--FCIS_12.4.0.0.0$HSBCHK_R7 :: Tanmay :: Master Account Replication :: 21-June-2018 :: Start
	tMasterAccount				FundPreferenceHdrTbl_Custom.MasterAccountApplicable%Type;
	tErrCd						SpResultTbl.ErrorCode%TYPE;
	tErrorDescription			SpResultTbl.Description%TYPE;
	--FCIS_12.4.0.0.0$HSBCHK_R7 :: Tanmay :: Master Account Replication :: 21-June-2018 :: End
	
	--Tarun@HSBC UAT/408 Changes 21-Aug-2018 Start
	t_TxnMergerRemarks	CorporateActionsDetTbl_Custom.TxnRemarks%Type;
	t_MergerExchangeRateDate	CorporateActionsMasterTbl.ExchangeRateDate%Type;
	--Tarun@HSBC UAT/408 Changes 21-Aug-2018 End
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: 12-Jul-2019 Starts
	tParkMoneyApp 		FundCustomInfoTbl_Custom.ParkMoneyApp%TYPE;
	tTPlusZeroMMFFund 	FundCustomInfoTbl_Custom.TPlusZeroMMFFund%TYPE;
	--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: 12-Jul-2019 Ends
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint16: UKTA-9234 :: Bikrant Amrit :: 12-June-2019 :: Starts
		t_ToFndValuationtime    	FundCustomInfoTbl_Custom.Valuationtime%Type;
		t_FrmFndValuationtime    	FundCustomInfoTbl_Custom.Valuationtime%Type;
		l_count						PLS_INTEGER;
		l_count1					PLS_INTEGER;
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint16: UKTA-9234 :: Bikrant Amrit :: 12-June-2019 :: Ends
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23:: UKTA-11782 :: Jesmin :: 05-Sep-2019 :: Starts
	tUkRdrAppl			clientctrytbl.FUNCTIONAPPLICABLE%TYPE;
	t_RDRApplicable		RDRParameters.RDRApplicable%TYPE;
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23:: UKTA-11782 :: Jesmin :: 05-Sep-2019 :: Starts
	tUKTxnStatus					NUMBER;--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23:: UKTA-12267 :: Manish Agrawal ::11-Sep-2019
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint31:: UKTA-14951 :: Sri Tatini :: 16-DEC-2019 :: Starts
	tDeferredCount_f				PLS_INTEGER;
	tDeferredCount_t				PLS_INTEGER;
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint31:: UKTA-14951 :: Sri Tatini :: 16-DEC-2019 :: Ends 
	
	tCDSCCONVOPTION 				VARCHAR2(1);----FCIS_12.4.0.0.0$HSBCHK_R13 :: CDSC :: 10FEB2020 :: POOJA YADAV 
	tPcount							PLS_INTEGER;
	tCONSWITCHLAGFORCONVTRADE		VARCHAR2(1);
	--FCIS_12.4.0.0.0$HSBCHK_R17 :: Sathiss :: Correction :: 24-Jul-2020 :: Start
	tstrDummy					VARCHAR2 (1);
	tEuroEquivalent     		ReinvestmentDetailsTbl.ReinvestmentEuroForFromFund%TYPE;
	tRateType           		VARCHAR2 (1);
	tBuySRCSerialNo     		ExchangeRateTbl.SerialNumber%TYPE;
	tSellSRCSerialNo    		ExchangeRateTbl.SerialNumber%TYPE;
	tDerivedSRCSerialNo 		ExchangeRateTbl.SerialNumber%TYPE;
	tErrorProc					spResultTbl.ProcedureName%TYPE;
	tErrorNumber				spResultTbl.ErrorNumber%TYPE;
	tSwitchInFBC				FundDemoGraphicsTbl.FundBaseCurrency%TYPE;
	tSwitchOutFBC				FundDemoGraphicsTbl.FundBaseCurrency%TYPE;
	tExchangeRateSource			SourceTbl.SourceID%TYPE;
	tAmtApplied					ConsolidatedTxnTbl.AmountApplied%TYPE;
	--FCIS_12.4.0.0.0$HSBCHK_R17 :: Sathiss :: Correction :: 24-Jul-2020 :: End
	--Pranath@UAT/1222 Changes 08-SEP-20 Starts
	tCheckBackDatedSicavTxn			VARCHAR2 (1) := 'N';
	--Pranath@UAT/1222 Changes 08-SEP-20 Ends
	
	PROCEDURE dbg(p_msg VARCHAR2) IS
		l_msg VARCHAR2(32767);
	BEGIN
		l_msg := 'spFmgGenPseudoSwitch_h_Custom ==>' || p_msg;
		Debug.pr_Debug('UT', l_msg);
	END dbg;

	PROCEDURE pr_log_error(p_function_id IN VARCHAR2, p_source VARCHAR2, p_err_code VARCHAR2, p_err_params VARCHAR2) IS
	BEGIN
		cspks_req_utils.pr_log_error(p_source, p_function_id, p_err_code, p_err_params);
	END pr_log_error;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
	--Shirish   18/12/2004 FCIS5.10 AFS Specific Pseudo Switch Details related changes Start
	PROCEDURE spSetLoadOverRideData(ipLoadId      OverrideReturnValuesTbl.LoadId%TYPE,
									ipFundID      OverrideReturnValuesTbl.FundID%TYPE,
									ipChangeType  OverrideReturnValuesTbl.ChangeType%TYPE,
									ipChangeValue OverrideReturnValuesTbl.ChangeValue%TYPE,
									ipGroupID     OverrideReturnValuesTbl.GroupID%TYPE,
									--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
									--,ipTobID            OverrideReturnValuesTbl_Custom.TOBID%TYPE             DEFAULT NULL --Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business
									--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
									--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT#764 :: Ramanjuneyalu :: 20-Feb-2017 :: Start
                                   ipCampaigncode Overridereturnvaluestbl.Campaigncode%TYPE,
                                   ipCampaignloadid Overridereturnvaluestbl.Campaignloadid%TYPE,
                                   ipProjectedretvalue Overridereturnvaluestbl.Projectedreturnvalue%TYPE
								   --FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT#764 :: Ramanjuneyalu :: 20-Feb-2017 :: Start
									) IS
		tCount NUMBER := 0;
		tTemp  NUMBER := 1;
		--Sushree AFS Retro on 13/12/2006 start
		--Anil@AFS-UAT5.10/6 on 21-Mar-2005 Start >>
		tPriceBasisLoad NUMBER;
		--Anil@AFS-UAT5.10/6 on 21-Mar-2005 End   <<
		--Sushree AFS Retro on 13/12/2006 start
	BEGIN

		--This condition is to avoid the duplication of LoadId..
		--Since in PseudoSwitchTbl there can be multiple records for same load
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
		/*
        IF pkgLoadOverRideData.COUNT > 0 THEN
            FOR i IN pkgLoadOverRideData.FIRST .. pkgLoadOverRideData.LAST  LOOP
                IF pkgLoadOverRideData(i).LoadId = ipLoadId THEN
        */
		-- "pkgLoadOverRideData" changed by "l_utdtxn04.v_overridereturnvaluestbl"
		IF l_utdtxn04.v_overridereturnvaluestbl.COUNT > 0 THEN
			FOR i IN l_utdtxn04.v_overridereturnvaluestbl.FIRST .. l_utdtxn04.v_overridereturnvaluestbl.LAST
			LOOP
				IF l_utdtxn04.v_overridereturnvaluestbl(i).LoadId = ipLoadId THEN
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
					tTemp := 0;
					EXIT; /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018*/
				END IF;
			END LOOP;
		END IF;

		--Sushree AFS Retro on 13/12/2006 start
		--Anil@AFS-UAT5.10/6 on 21-Mar-2005 Start >>
		BEGIN
			SELECT NVL(PRICEBASISLOAD, 0)
			  INTO tPriceBasisLoad
			  FROM Loadtbl
			 WHERE Loadid = ipLoadId
				  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				  --AND     AuthType     = 'A';
			   AND Record_Stat = 'O'
			   AND Once_Auth = 'Y';
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		EXCEPTION
		    WHEN NO_DATA_FOUND THEN
			 tPriceBasisLoad := 0;
			WHEN OTHERS THEN
				tPriceBasisLoad := 0;
		END;
		--Anil@AFS-UAT5.10/6 on 21-Mar-2005 End   <<
		--Sushree AFS Retro on 13/12/2006 End

		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
		--tCount := pkgLoadOverRideData.COUNT + 1;
		tCount := l_utdtxn04.v_overridereturnvaluestbl.COUNT + 1;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		--Sushree AFS Retro on 13/12/2006 start
		--Anil@AFS-UAT5.10/6 on 21-Mar-2005 Start >>
		--Pricebasis Loads should not be Allowed FOR Load override
		--IF tTemp = 1 THEN
		IF tPriceBasisLoad = 0 AND tTemp = 1 THEN
			--Anil@AFS-UAT5.10/6 on 21-Mar-2005 End   <<
			--Sushree AFS Retro on 13/12/2006 End
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
			/*
            pkgLoadOverRideData(tCount) .LoadId         := ipLoadId;
            pkgLoadOverRideData(tCount) .FundID         := ipFundID;
            pkgLoadOverRideData(tCount) .ChangeType     := ipChangeType;
            pkgLoadOverRideData(tCount) .ChangeValue     := ipChangeValue;
            pkgLoadOverRideData(tCount) .GroupID         := ipGroupID;
            --Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
            pkgLoadOverRideData(tCount) .TOBID             := ipTOBID;
            --Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
            */
			l_utdtxn04.v_overridereturnvaluestbl(tCount).LoadId := ipLoadId;
			l_utdtxn04.v_overridereturnvaluestbl(tCount).FundID := ipFundID;
			l_utdtxn04.v_overridereturnvaluestbl(tCount).ChangeType := ipChangeType;
			l_utdtxn04.v_overridereturnvaluestbl(tCount).ChangeValue := ipChangeValue;
			l_utdtxn04.v_overridereturnvaluestbl(tCount).GroupID := ipGroupID;
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
			--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT#764 :: Ramanjuneyalu :: 20-Feb-2017 :: Start
			l_utdtxn04.v_overridereturnvaluestbl(tcount).Campaigncode         := ipCampaigncode;
			l_utdtxn04.v_overridereturnvaluestbl(tcount).Campaignloadid 	   := ipCampaignloadid;
			l_utdtxn04.v_overridereturnvaluestbl(tcount).Projectedreturnvalue := ipProjectedretvalue;
			DBG('Campaign load ids projected value :' || l_utdtxn04.v_overridereturnvaluestbl(tcount).projectedreturnvalue);
			--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT#764 :: Ramanjuneyalu :: 20-Feb-2017 :: End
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
			COMMIT;	
			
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
			COMMIT;
	END spSetLoadOverRideData;

	PROCEDURE spFillLoadOverrideDetails(ipUnitholderID    IN ConsolidatedTxnTbl.UnitHolderID%TYPE,
										ipFundID          IN ConsolidatedTxnTbl.FundID%TYPE,
										ipCIFNumber       IN ConsolidatedTxnTbl.CIFNumber%TYPE,
										ipTransactionDate IN ConsolidatedTxnTbl.TransactionDate%TYPE) IS

		FillLoadOverrideErr EXCEPTION;
		tUHDeal             pkgTransactionDal.UnitholderDealTblTyp;
		tLoadDetails        pkgTransactionDal.LoadDetailsTblTyp;
		blnUHDealMaintained BOOLEAN := FALSE;
		--tLoadOverRideData               pkgTransaction.LoadOverride_TabType;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
		--tLoadOverRideData               pkgAuthorise.LoadOverrideRetValRec;
		tLoadOverRideData pkgTransactionBll.ty_tb__overridereturnvaluestbl;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		j               NUMBER := 0;
		tChangeValue    NUMBER := 0;
		Tempidx         NUMBER := 0;
		BaseReturnValue NUMBER := 0;
		--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
		k NUMBER := 0;
		m INTEGER := 0;

		CURSOR cTOB_Loaddetails(pTobid TOBMaintenanceDetTbl_Custom.TobId%TYPE, pLoadID TOBMaintenanceDetTbl_Custom.LoadID%TYPE) IS
			SELECT SlabSeqNo, SlabFromAmount, SlabToAmount, ReturnValue
			  FROM TOBMaintenanceDetTbl_Custom
			 WHERE TOBID = pTOBID
			   AND LoadID = pLoadID
			--AND     AuthType     = 'A'; --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
			;

		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
		--tLoadOverrideRec                pkgTransaction.LoadOverride_TabType;
		--same defined globally and changed the value
		--"tLoadOverrideRec" is replaced by "l_utdtxn04.v_overridereturnvaluestbl"
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End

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
					--Sandip@HSBC UAT \3060
				ELSE
					blnUHDealMaintained := FALSE;
				END IF;
				--Sandip@HSBC UAT\3060

				--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start

				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--IF l_utdtxn04.v_overridereturnvaluestbl(i).TOBID IS NOT NULL THEN
				IF l_utdtxn04_Custom.v_constxncustom.TOBID IS NOT NULL THEN
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
					k := 0;
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
					--FOR eachtobrec in cTOB_Loaddetails(l_utdtxn04.v_overridereturnvaluestbl(i).TOBID,l_utdtxn04.v_overridereturnvaluestbl(i).LoadID) LOOP
					FOR eachtobrec IN cTOB_Loaddetails(l_utdtxn04_Custom.v_constxncustom.TOBID, l_utdtxn04.v_overridereturnvaluestbl(i).LoadID)
					LOOP
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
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
					--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End

					pkgTransactionDal.spGetLoadDetailsInfo(l_utdtxn04.v_overridereturnvaluestbl(i).LoadID, tLoadDetails, pkgError);
				END IF; --Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business    --salonee change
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

						tLoadOverRideData(j).FundID := l_utdtxn04.v_overridereturnvaluestbl(i).FundID;
						--tLoadOverRideData(j).UnitHolderID := pkgLoadOverRideData(i).UnitHolderID;
						tLoadOverRideData(j).UnitHolderID := ipUnitholderID;
						tLoadOverRideData(j).TransactionDate := iptransactiondate;
						tLoadOverRideData(j).LoadID := l_utdtxn04.v_overridereturnvaluestbl(i).LoadID;
						tLoadOverRideData(j).SlabSeqNo := tLoadDetails(k).SlabSeqNo;
						tLoadOverRideData(j).SlabFromDate := tLoadDetails(k).SlabFromDate;
						tLoadOverRideData(j).SlabToDate := tLoadDetails(k).SlabToDate;
						tLoadOverRideData(j).SlabFromAmount := tLoadDetails(k).SlabFromAmount;
						tLoadOverRideData(j).SlabToAmount := tLoadDetails(k).SlabToAmount;
						tLoadOverRideData(j).SlabFromUnits := tLoadDetails(k).SlabFromUnits;
						tLoadOverRideData(j).SlabToUnits := tLoadDetails(k).SlabToUnits;
						tLoadOverRideData(j).SlabFromDays := tLoadDetails(k).SlabFromPeriod;
						tLoadOverRideData(j).SlabToDays := tLoadDetails(k).SlabToPeriod;
						tLoadOverRideData(j).FloorValue := tLoadDetails(k).FloorValue;
						tLoadOverRideData(j).CeilingValue := tLoadDetails(k).CeilingValue;
						tLoadOverRideData(j).GroupID := l_utdtxn04.v_overridereturnvaluestbl(i).GroupID;
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
						--tLoadOverRideData(j).TOBID            := l_utdtxn04.v_overridereturnvaluestbl(i).TOBID;--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
						--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT#764 :: Ramanjuneyalu :: 20-Feb-2017 :: Start
						tLoadOverRideData(J).Campaigncode := l_utdtxn04.v_overridereturnvaluestbl(i).Campaigncode;
						tLoadOverRideData(J).Campaignloadid := l_utdtxn04.v_overridereturnvaluestbl(i).Campaignloadid;
						tLoadOverRideData(J).Projectedreturnvalue := l_utdtxn04.v_overridereturnvaluestbl(i).Projectedreturnvalue;
						--FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT#764 :: Ramanjuneyalu :: 20-Feb-2017 :: End
						IF blnUHDealMaintained THEN
							Tempidx := 0;
							--Sandip@HSBC UAT\3060
							IF tUHDeal.COUNT > 0 THEN
								--Sandip@HSBC UAT\3060
								FOR l IN tUHDeal.FIRST .. tUHDeal.LAST
								LOOP
									IF tUHDeal(l).LoadID = l_utdtxn04.v_overridereturnvaluestbl(i).LoadID AND tUHDeal(l).SlabNo = tLoadDetails(k)
									.SlabSeqNo THEN
										Tempidx := l;
									END IF;
								END LOOP;
								--Sandip@HSBC UAT\3060
							END IF;
							--Sandip@HSBC UAT\3060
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
						--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
						ELSE
							Dbg('Inside Else');
						--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends							
						END IF;

						tLoadOverRideData(j).OverridenReturnValue := tChangeValue;
						tLoadOverRideData(j).ChangeType := l_utdtxn04.v_overridereturnvaluestbl(i).ChangeType;
						tLoadOverRideData(j).ChangeValue := l_utdtxn04.v_overridereturnvaluestbl(i).ChangeValue;

						--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
						IF pkTOBApplicable <> 0 THEN
							m := m + 1;
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016    --tLoadOverrideRec is replaced by l_utdtxn04.v_overridereturnvaluestbl
							l_utdtxn04.v_overridereturnvaluestbl(m).FundID := tLoadOverRideData(j).FundID;
							l_utdtxn04.v_overridereturnvaluestbl(m).UnitHolderID := tLoadOverRideData(j).UnitHolderID;
							l_utdtxn04.v_overridereturnvaluestbl(m).LoadID := tLoadOverRideData(j).LoadID;
							l_utdtxn04.v_overridereturnvaluestbl(m).SlabSeqno := tLoadOverRideData(j).SlabSeqno;
							l_utdtxn04.v_overridereturnvaluestbl(m).SlabFromDate := tLoadOverRideData(j).SlabFromDate;
							l_utdtxn04.v_overridereturnvaluestbl(m).SlabToDate := tLoadOverRideData(j).SlabToDate;
							l_utdtxn04.v_overridereturnvaluestbl(m).SlabFromAmount := tLoadOverRideData(j).SlabFromAmount;
							l_utdtxn04.v_overridereturnvaluestbl(m).SlabToAmount := tLoadOverRideData(j).SlabToAmount;
							l_utdtxn04.v_overridereturnvaluestbl(m).SlabFromUnits := tLoadOverRideData(j).SlabFromUnits;
							l_utdtxn04.v_overridereturnvaluestbl(m).SlabToUnits := tLoadOverRideData(j).SlabToUnits;
							l_utdtxn04.v_overridereturnvaluestbl(m).SlabFromDays := tLoadOverRideData(j).SlabFromDays;
							l_utdtxn04.v_overridereturnvaluestbl(m).SlabToDays := tLoadOverRideData(j).SlabToDays;
							l_utdtxn04.v_overridereturnvaluestbl(m).FloorValue := tLoadOverRideData(j).FloorValue;
							l_utdtxn04.v_overridereturnvaluestbl(m).CeilingValue := tLoadOverRideData(j).CeilingValue;
							l_utdtxn04.v_overridereturnvaluestbl(m).OriginalReturnValue := tLoadOverRideData(j).OriginalReturnValue;
							l_utdtxn04.v_overridereturnvaluestbl(m).OverridenReturnValue := tLoadOverRideData(j).OverridenReturnValue;
							l_utdtxn04.v_overridereturnvaluestbl(m).ChangeType := tLoadOverRideData(j).ChangeType;
							l_utdtxn04.v_overridereturnvaluestbl(m).ChangeValue := tLoadOverRideData(j).ChangeValue;
							l_utdtxn04.v_overridereturnvaluestbl(m).GroupID := tLoadOverRideData(j).GroupID;
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
							--l_utdtxn04.v_overridereturnvaluestbl(m).TOBID                 :=   tLoadOverRideData(j).TOBID;
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
						END IF;
						--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
					END LOOP;
				END IF;
			END LOOP;
			l_utdtxn04.v_overridereturnvaluestbl.DELETE;
			l_utdtxn04.v_overridereturnvaluestbl := tLoadOverRideData;

			--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
			IF pkTOBApplicable <> 0 THEN
				-- Ajay HSBC UAT/3709 Start
				--IF NOT PkgTransactionBll.SfValidateTOBLoadDetails(ipFundID,ipTransactionDate,tLoadOverrideRec,pkgError) THEN
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--IF NOT PkgTransactionBll.SfValidateTOBLoadDetails(ipFundID,ipTransactionDate,l_utdtxn04.v_overridereturnvaluestbl,'02','PS',pkgError) THEN
				IF NOT
					pkgTxnBll_Custom.sfValidateTOBLoadDetails(ipFundID, ipTransactionDate, l_utdtxn04.v_overridereturnvaluestbl, '02', 'PS', pkgError) THEN
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
					-- Ajay HSBC UAT/3709 End
					dbg('Call failed in Pkgtransactionbll.SfValidateTOBLoadDetails' || pkgError.ErrorCode);
					RETURN;
				END IF;
			END IF;
			--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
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
			spInsertResultTbl(opErrorCode, opErrorTable, opErrorMsg, 'spFillLoadOverrideDetails', ipKeyString, opErrorNumber, NULL);
			COMMIT;	
			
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
			COMMIT;
	END spFillLoadOverrideDetails;

	PROCEDURE spSetDeriveLoadOverrideData(ipDerivedLoadId DerivedOverrideRetValTempTbl.DerivedLoadID%TYPE,
										  ipFundID        DerivedOverrideRetValTempTbl.FundID%TYPE,
										  ipParentLoadId  DerivedOverrideRetValTempTbl.ParentLoadID%TYPE,
										  ipChangeType    DerivedOverrideRetValTempTbl.ChangeType%TYPE,
										  ipChangeValue   DerivedOverrideRetValTempTbl.ChangeValue%TYPE) IS
		tCount NUMBER := 0;
	BEGIN

		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
		--here "pkgDerivedLoadOverRideData" will be changed by "l_utdtxn04.v_derivedoverrideretvaltbl"
		--tCount                     :=   pkgDerivedLoadOverRideData.COUNT + 1;
		tCount := l_utdtxn04.v_derivedoverrideretvaltbl.COUNT + 1;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End

		IF ipChangeType IS NOT NULL AND ipChangeValue IS NULL THEN
			opErrorCode   := 'E-NULLDLOADOVER';
			opErrorMsg    := 'Change Value Can Not be NULL';
			opErrorNumber := 90038;
			pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
			RETURN;
		END IF;

		IF ipChangeType IS NULL AND ipChangeValue IS NOT NULL THEN
			opErrorCode   := 'E-INVCHANGETYPE';
			opErrorMsg    := 'Invalid change type';
			opErrorNumber := 90034;
			pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
			RETURN;
		END IF;

		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
		/*
        pkgDerivedLoadOverRideData(tCount).DerivedLoadId        := ipDerivedLoadId;
        pkgDerivedLoadOverRideData(tCount).FundID               := ipFundID;
        pkgDerivedLoadOverRideData(tCount).ParentLoadId         := ipParentLoadId;
        IF ((ipChangeType IS NOT NULL AND ipChangeValue IS NULL) OR (ipChangeType IS NULL AND ipChangeValue IS NOT NULL)) THEN
            pkgDerivedLoadOverRideData(tCount).ChangeType           := NULL;
            pkgDerivedLoadOverRideData(tCount).ChangeValue          := NULL;
        ELSE
            pkgDerivedLoadOverRideData(tCount).ChangeType           := ipChangeType;
            pkgDerivedLoadOverRideData(tCount).ChangeValue          := ipChangeValue;
        END IF;
        */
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
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End

	EXCEPTION
	    WHEN NO_DATA_FOUND THEN
			 opErrorCode   := 'E-SQLERR';
			opErrorMsg    := SUBSTR(SQLERRM, 1, 255);
			opErrorNumber := 20225;	
			
		WHEN OTHERS THEN
			opErrorCode   := 'E-SQLERR';
			opErrorMsg    := SUBSTR(SQLERRM, 1, 255);
			opErrorNumber := 20225;

	END spSetDeriveLoadOverrideData;

	PROCEDURE spFillDerivedLODetails(ipUnitholderID    IN ConsolidatedTxnTbl.UnitHolderID%TYPE,
									 ipFundID          IN ConsolidatedTxnTbl.FundID%TYPE,
									 ipCIFNumber       IN ConsolidatedTxnTbl.CIFNumber%TYPE,
									 ipTransactionDate IN ConsolidatedTxnTbl.TransactionDate%TYPE) IS

		FillDerivedLoadOverrideErr EXCEPTION;
		tUHDeal             pkgTransactionDal.UnitholderDealTblTyp;
		tDerivedLoadDetails pkgTransactionDal.DerivedLoadDetailsTblTyp;
		blnUHDealMaintained BOOLEAN := FALSE;
		--tDerivedLoadOverRideData      pkgTransaction.DerivedLoadOverride_TabType;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
		--tDerivedLoadOverRideData      pkgAuthorise.DerivedLoadOverrideRetValRec;
		tDerivedLoadOverRideData pkgTransactionBll.ty_tb_derivedoverrideretvaltbl;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
		j               NUMBER := 0;
		tChangeValue    NUMBER := 0;
		Tempidx         NUMBER := 0;
		BaseReturnValue NUMBER := 0;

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
					--Sandip@HSBC UAT/3060
				ELSE
					blnUHDealMaintained := FALSE;
				END IF;
				--Sandip@HSBC UAT/3060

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
						-- Mohith added on 24/12 IUT error FCIS5.10
						tDerivedLoadOverRideData(j).TransactionDate := ipTransactionDate;
						-- Mohith added on 24/12 IUT error FCIS5.10

						IF blnUHDealMaintained THEN
							Tempidx := 0;
							--Sandip@HSBC UAT/3060
							IF tUHDeal.COUNT > 0 THEN
								--Sandip@HSBC UAT/3060
								FOR l IN tUHDeal.FIRST .. tUHDeal.LAST
								LOOP
									IF tUHDeal(l).LoadID = l_utdtxn04.v_derivedoverrideretvaltbl(i).DerivedLoadID THEN
										Tempidx := l;
									END IF;
								END LOOP;
								--Sandip@HSBC UAT/3060
							END IF;
							--Sandip@HSBC UAT/3060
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
						--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
						ELSE
							Dbg('Inside Else');
						--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends							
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
	--Shirish   18/12/2004 FCIS5.10 AFS Specific Pseudo Switch Details related changes End

BEGIN
	dbg('---------------Inside spFmgGenPseudoSwitch_h_Custom----------------------');
	dbg('*****************************************************************************************************************************');
	dbg('ipKeyString ' || ipKeyString);
	dbg('ipModuleID ' || ipModuleID);
	dbg('ipAppDate ' || to_char(ipAppDate, 'dd-mon-yyyy'));
	dbg('ipFundID ' || ipFundID);
	dbg('*****************************************************************************************************************************');
	/*--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1519 :: Salonee :: 01-Aug-2016 :: Start
	l_utdtxn04.v_ConsolidatedTxnTbl.DELETE;
	l_utdtxn04.v_TxnSettlementTbl.DELETE;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1519 :: Salonee :: 12-Aug-2016 :: End*/
	--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sanjay Ajit :: Issue 32,57 :: 11-Nov-2020 :: Starts
	Dbg('Before calling pkgTransactionBll_h_Custom.sfSetCalledFromBatch');
	IF NOT pkgTransactionBll_h_Custom.sfSetCalledFromBatch THEN
		Dbg('Failed in pkgTransactionBll_h_Custom.sfSetCalledFromBatch');
		RAISE RetNext;
	END IF;
	Dbg('After calling pkgTransactionBll_h_Custom.sfSetCalledFromBatch');
	--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sanjay Ajit :: Issue 32,57 :: 11-Nov-2020 :: Ends
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #825 :: Salonee :: 22-Jul-2016 :: Start
	SELECT NVL(COMMITCOUNTER,5)
	INTO PKGCOMMITCOUNTER
    	FROM DEFAULTSTBL WHERE FPKEY = IPMODULEID;
    	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #825 :: Salonee :: 22-Jul-2016 :: End
	--Girish, FCIS5.5 ITR2 SCF#51 30/Mar/2004 Start,
	opErrorCode   := 'E-SQLERR';
	opErrorTable  := 'CONSOLIDATEDTXNTBL';
	opErrorMsg    := 'Critical Databse Error';
	opErrorNumber := 20058;
	--Girish, FCIS5.5 ITR2 SCF#51 30/Mar/2004 End
	--Vazeem@HSBC FCIS6.1 UT#49 On 18-Feb-2006 Start
	spCmnCheckClientCtry('PSEUDOCMNPRICE', tPseudoCmnPriceDt, ipModuleId);
	--Vazeem@HSBC FCIS6.1 UT#49 On 18-Feb-2006 End

	--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
	spCmnCheckClientCtry('PRICECURRENCY', tPriceCurrencyParam, ipModuleId);
	--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End

	--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
	spCmnCheckClientCtry('TOBAPPLICABLE', pkTOBApplicable, ipModuleId);
	--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End

	IF NVL(ipAppdate, TO_DATE('11-DEC-1800', 'DD-MON-YYYY')) = TO_DATE('11-DEC-1800', 'DD-MON-YYYY') THEN
		dbg('Application date can not be null');
		opErrorCode   := 'I-FAIL';
		opErrorNumber := 'Application date can not be null';
		RAISE RetNext;
	END IF;

	--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
	dbg('ipTransactionNumber ' || ipTxnNum);
	dbg('ipGOOrNot ' || ipGOOrNot);

	--Ashok@HSBC FCIS6.5 UAT/2053 Start - 07-Jul-2009
	tRestrictedAMCs := sfGetParamText('PSGENRESTRICTEDAMCS', 'PSGENRESTRICTEDAMCS');
	--Ashok@HSBC FCIS6.5 UAT/2053 End - 07-Jul-2009
	--Prathish@AFS-LIVE5.10/234-CR42 - 13-Sep-2005 - Start
	spCmnCheckClientCtry('AFSSPECIFIC', tAFSspecific, ipModuleID);
	--Prathish@AFS-LIVE5.10/234-CR42 - 13-Sep-2005 - End
	--Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<

	dbg('tRestrictedAMCs' || tRestrictedAMCs);
	spcmncheckclientctry('UKTXNSTATUS',tUKTxnStatus,PkgGlobal.ModuleID);--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23:: UKTA-12267 :: Manish Agrawal ::11-Sep-2019

	--Ashok introduced this parameter in order to restrict PseudoSwitch Generation for few AMCs
	--maintained at ParamsTbl
	FOR EachRec IN c_PseudoSwitch
	LOOP
		/* Savepoint to rollback in case of exception   */
		BEGIN
			dbg('I am executing for the txn......' || EachRec.TransactionNumber);
			SAVEPOINT NoUpdate;

			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1519 :: Salonee :: 01-Aug-2016 :: Start
			l_utdtxn04 			:= NULL;
			l_utdtxn04_Custom 	:= NULL;
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1519 :: Salonee :: 01-Aug-2016 :: End

			--Start FC v IS6.5.0.0.HSBCHK.4.0 ITR1 SFR#26
			tMMFFund      := 0;
			tRedConfCount := 0;
			--Manisha GO : START
			BEGIN
				SELECT CommonDealingDate INTO tCommonDealingDate
				FROM ConsolidatedTxnTbl_Custom
				WHERE TransactionNumber = EachRec.TransactionNumber;
			EXCEPTION
			    WHEN NO_DATA_FOUND THEN
			        tCommonDealingDate := NULL;
				WHEN OTHERS THEN
					tCommonDealingDate := NULL;
						
			END;
			IF tCommonDealingDate IS NOT NULL THEN
				pkgtxnbll_custom.pkgSicavflag := 'Y';
			ELSE
				pkgtxnbll_custom.pkgSicavflag := 'N';
			END IF;			
			--Mnaisha GO : End
			FOR recMMFFund IN cur_MMFFund(EachRec.FundID)
			LOOP
				tMMFFund := recMMFFund.MMFFund;
			END LOOP;

			IF tMMFFund <> 0 THEN
				--Start FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR2 SFR#10
				IF EachRec.TransactionMode = 'P' AND EachRec.PercentApplied = 100 THEN
					SELECT 	COUNT (1)
					INTO 	tRedConfCount
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
					--FROM redemptionconfirmationtbl a
					--FCIS_12.3.0.0$HSBCHK_R2 :: iut2 :#446 :: Nagaraju B:: 20-Jan-2017 :: Start
					--FROM Redemption_Conf_Tab a
					FROM 	RedemptionConfirmTbl_Custom a
					--FCIS_12.3.0.0$HSBCHK_R2 :: iut2 :#446 :: Nagaraju B:: 20-Jan-2017 :: End
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
					WHERE 	a.TransactionNumber = EachRec.TransactionNumber;

					IF tRedConfCount = 0 THEN
						dbg('MMF fund...redemption not confirmed');
						opErrorCode   := 'E-TXNNOTCONFIRMED';
						opErrorNumber := 20384;
						opErrorMsg    := 'Transaction is not confirmed';
						pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
						RAISE BODExcep;
					END IF;
				END IF;
				--End FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR2 SFR#10
			END IF;
			--End FC v IS6.5.0.0.HSBCHK.4.0 ITR1 SFR#26

			--Soujanya, FCIS 6.3 OMIA GAPS OMIA/PWT/006,05-APR-2006 Start
			--Start Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
			/*
            tpseudoswitchlagCalendarbasis   :=  NULL;
            tpseudoswitchlag                :=  NULL;
            truleeffectivedate              :=  NULL;

            IF C_PseudoSwitchLagDet%isopen THEN
                Close C_PseudoSwitchLagDet;
            END IF;

            FOR Eachlag In C_PseudoSwitchLagDet(EachRec.FundID,EachRec.TransactionDate,EachRec.TransactionType)
            LOOP
                tpseudoswitchlagCalendarbasis   :=  eachlag.pseudoswitchlagCalendarbasis ;
                tpseudoswitchlag                :=  eachlag.pseudoswitchlag;
                truleeffectivedate              :=  eachlag.ruleeffectivedate;
            END LOOP;

            tPrevworkingdate := EachRec.settlementdate;

            dbg('tPrevworkingdate BEFORE......'||tPrevworkingdate);

            IF NVL(tpseudoswitchlag,0) > 0 THEN

                IF tpseudoswitchlagCalendarbasis ='S' THEN
                    tEntityId   := 'SYSTEM';
                    tEntityType := 'S';
                ELSIF tpseudoswitchlagCalendarbasis='A' THEN
                    tEntityId   :=  NULL;
                    IF c_GetEntityid%isopen THEN
                        Close c_GetEntityid;
                    END IF;
                    FOR Eachlag In c_GetEntityid(EachRec.FundID,truleeffectivedate)
                    LOOP
                        tEntityId   :=  eachlag.AMCID ;
                    END LOOP;
                    tEntityType := 'M';
                ELSIF tpseudoswitchlagCalendarbasis='F' THEN
                    tEntityId   := EachRec.FundID;
                    tEntityType := 'F';
                END IF;

                spFmgGetPrevWorkDate
                (
                    EachRec.settlementdate,
                    tpseudoswitchlag,
                    tPrevworkingdate,
                    opErrorCode,
                    opErrorMsg,
                    ipModuleID,
                    tEntityId,
                    tEntityType
                );

                dbg('tEntityId......'||tEntityId);
                dbg('tEntityType AFTER......'||tEntityType);

            END IF;

            IF tPrevworkingdate >   ipAppDate THEN
                Raise LoopNext;
            END IF;

            dbg('tPrevworkingdate AFTER......'||tPrevworkingdate);
            */
			--End Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
			--Soujanya, FCIS 6.3 OMIA GAPS OMIA/PWT/006,05-APR-2006 End
			--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS- UAT5.5/151 - 10-Jun-2004 - Start)
			--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanmay :: 12-Oct-2017 :: IUT#262::Starts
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
					opErrorProc   := 'spFmgGenPseudoSwitch_h_Custom';
					pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
					CLOSE c_Pseudosub;
					RAISE BODExcep;
				END IF;
			If tPseudoSwitchDetailsTbl.SubscriptionTransactionDate Is Not Null Then
				tTransactionDate := tPseudoSwitchDetailsTbl.SubscriptionTransactionDate;
			Else
				tTransactionDate := EachRec.TransactionDate;
			End If;
			--Code commented as we are taking the pre-stored variable....
			/*
			spGetPseudoSwitchLag_h_Custom(EachRec.FundID,
							EachRec.SubscriptionFundID,
							tSwitchLag,
							tPSLagOption,
							tCalendarBasis,
							tDateDerivationBasic
							);

			dbg('After spGetPseudoSwitchLag');

			IF tPSLagOption = 'T' THEN
				tTransactionDate := EachRec.TransactionDate;
			ELSIF tPSLagOption = 'P' THEN
				tTransactionDate := EachRec.FromPriceDate;
				IF tTransactionDate IS NULL THEN
					DBG('Dealing date is null.');
					FOR EachCur IN cur_Allocation(EachRec.TransactionNumber)
					LOOP
						tTransactionDate := EachCur.PriceDate;
					END LOOP;
				END IF;
			ELSIF tPSLagOption = 'D' THEN
				tTransactionDate := EachRec.DealingDate;
			ELSIF tPSLagOption = 'S' THEN
				tTransactionDate := EachRec.SettlementDate;
			END IF;

			IF NVL(tPSLagOption,'N') = 'N' THEN
				tTransactionDate := EachRec.TransactionDate;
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
						 WHERE FundID = EachRec.FundID
						   AND LatestRule <> 0;
						DBG('tHolidayEntityID..' || tHolidayEntityID);
					ELSIF tCalendarBasis = 'F' THEN
						tHolidayEntityType := 'F';
						tHolidayEntityID   := EachRec.FundID;
					END IF;


					DBG('tTransactionDate ..' || tTransactionDate);
					DBG(' tSwitchLag : ' || tSwitchLag || ' ' || '::tTransactionDate : ' || tTransactionDate || ' ' || '::tHolidayEntityID : ' ||
						tHolidayEntityID || ' ' || '::tHolidayEntityType : ' || tHolidayEntityType || ' ' || ':: tCalendarBasis : ' ||
						tCalendarBasis);
					spFmgGetNextWorkDate(tTransactionDate, --ipCurrentDate
										 tSwitchLag, --ipNumberOfDays
										 tNextWorkDate, --opNextWorkingDate
										 opErrorCode, --opErrorCode
										 opErrorMsg, --opErrorMsg
										 ipModuleID, --ipModuleID
										 tHolidayEntityID, --ipEntityId
										 tHolidayEntityType --ipEntityType
										 );
					IF opErrorCode <> 'I-SUCCESS' THEN
						RAISE BODExcep;
					END IF;

					DBG('tNextWorkDate..' || tNextWorkDate);
					tTransactionDate := tNextWorkDate;

				ELSE
					tTransactionDate := tTransactionDate + tSwitchLag;
				End If;


				--There is a chance that tTransactionDate falls on Holiday
				spFMGGetCalendarDetails(tTransactionDate --ipAppDate
									   ,
										1 --ipNumberOfDaysPre
									   ,
										1 --ipNumberOfDaysNext
									   ,
										ipModuleID --ipModuleId
									   ,
										tHoliday --opHoliday
									   ,
										tPreviousWorkDate --opPrevWorkDate
									   ,
										tNextWorkDate --opNextWorkDate
									   ,
										opErrorCode --opErrCode
									   ,
										opErrorMsg --opErrDescription
									   ,
										EachRec.SubscriptionFundID --ipEntityId
									   ,
										'F' --ipEntityType
										);

				IF opErrorCode <> 'I-SUCCESS' THEN
					RAISE BODExcep;
				END IF;

				IF tholiday <> 0 THEN
					tTransactionDate := tNextWorkDate;
				END IF;

			End If;
			*/
			--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanmay :: 12-Oct-2017 :: IUT#262::ENDS
			--Pankaj R5 End
			--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint16: UKTA-9234 :: Bikrant Amrit :: 12-June-2019 :: Starts
			spgetpseudoswitchlag_h_custom(	Eachrec.fundid,
											Eachrec.SubscriptionFundID,
											tSwitchLag,
											tPSLagOption,
											tCalendarBasis,
											tDateDerivationBasic
										  );
			Dbg('tSwitchLag--->'||tSwitchLag);
			Dbg('tPSLagOption--->'||tPSLagOption);
			Dbg('tCalendarBasis--->'||tCalendarBasis);
			Dbg('tDateDerivationBasic--->'||tDateDerivationBasic);
			dbg('EachRec.orderreceiveddate'||EachRec.orderreceiveddate);
			dbg('EachRec.orderreceivedtime'||EachRec.orderreceivedtime);
			
			--FCIS_12.4.0.0.0$HSBCHK_R13 :: CDSC :: 10FEB2020 :: POOJA YADAV :: STARTS
			BEGIN
				SELECT NVL(A.CDSCCONVOPTION,'~'),NVL(CONSWITCHLAGFORCONVTRADE,0)
				INTO tCDSCCONVOPTION,tCONSWITCHLAGFORCONVTRADE
				FROM FundCustomInfoTbl_Custom A, FundDemoGraphicsTbl B,GENERALOPERATINGRULESTBL C 
				WHERE A.FUNDID = Eachrec.fundid
				AND A.FUNDID = B.FundID
				AND A.FUNDID = C.FUNDID
				AND B.FUNDID = C.FUNDID
				AND A.RuleEffectiveDate = B.RuleEffectiveDate
				AND A.RuleEffectiveDate = C.RuleEffectiveDate
				AND B.RuleEffectiveDate = C.RuleeffectiveDate
				and C.CDSCFUND <> 'N'
				And B.LatestRule<>0
				And B.Once_Auth = 'Y'
				And B.Record_Stat = 'O';
				
				SELECT COUNT(1)
				INTO tPcount
				FROM FUNDDEMOGRAPHICSTBL A, GENERALOPERATINGRULESTBL B
				WHERE A.FUNDID = Eachrec.SubscriptionFundID
				AND  A.FUNDID = B.FUNDID
				AND A.RuleEffectiveDate = B.RuleEffectiveDate
				AND A.LATESTRULE <> 0
				AND A.AUTH_STAT ='A'
				AND B.CDSCFUND = 'N';
				
			EXCEPTION
				WHEN NO_DATA_FOUND THEN 
					tCDSCCONVOPTION := 0;
				WHEN OTHERS THEN 
					tCDSCCONVOPTION := 0;
			END;
			
			DBG('tCDSCCONVOPTION:'||tCDSCCONVOPTION);
			DBG('tPcount:'||tPcount);
			DBG('tCONSWITCHLAGFORCONVTRADE:'||tCONSWITCHLAGFORCONVTRADE);
			IF tCDSCCONVOPTION <> '~' and tPcount >0 and tCONSWITCHLAGFORCONVTRADE = 'N' THEN
				tSwitchLag := 0;
				tPSLagOption := 'T';
			END IF;
			Dbg('tSwitchLag--->'||tSwitchLag);
			--FCIS_12.4.0.0.0$HSBCHK_R13 :: CDSC :: 10FEB2020 :: POOJA YADAV :: ENDS
			SELECT COUNT(G.MaintainTradingBox)
				INTO l_count
			FROM GeneralOperatingrulestbl G, FundDemoGraphicsTbl f
			WHERE G.FundID = Eachrec.fundid
				AND f.fundid = Eachrec.fundid
				AND G.RuleEffectiveDate = f.RuleEffectiveDate
				AND G.MaintainTradingBox = 1
				AND f.LatestRule <> 0
				AND f.FundEnabled <> 0
				AND f.Once_Auth = 'Y'
				AND f.Record_Stat = 'O';

			SELECT COUNT(G.MaintainTradingBox)
				INTO l_count1
			FROM GeneralOperatingrulestbl G, FundDemoGraphicsTbl f
			WHERE G.FundID = Eachrec.SubscriptionFundID
				AND f.fundid = Eachrec.SubscriptionFundID
				AND G.RuleEffectiveDate = f.RuleEffectiveDate
				AND G.MaintainTradingBox = 1
				AND f.LatestRule <> 0
				AND f.FundEnabled <> 0
				AND f.Once_Auth = 'Y'
				AND f.Record_Stat = 'O';
			dbg('l_count=====>'||l_count);
			dbg('l_count1====>'||l_count1);
			IF l_count = 1 and l_count1 = 1 THEN
				Begin
					Select NVL(FC.Valuationtime,0)
					Into t_ToFndValuationtime
					From FundCustomInfoTbl_Custom FC, FundDemographicsTbl FD
					Where Fc.FundID = Eachrec.SubscriptionFundID
					And FC.FundID = FD.FundID
					And FC.RuleeffectiveDate = FD.RuleeffectiveDate
					And FD.LatestRule<>0
					And FD.Once_Auth = 'Y'
					And FD.Record_Stat = 'O';
				Exception
					When No_Data_Found THEN
						dbg('No Records for Valuationtime in FundCustomInfoTbl_Custom for '||Eachrec.SubscriptionFundID);
						t_ToFndValuationtime :='00:00';
					When Others Then
						Dbg('Failed in Selecting Valuationtime in FundCustomInfoTbl_Custom for '||Eachrec.SubscriptionFundID);
						t_ToFndValuationtime:='00:00';
				End;
				Dbg('t_ToFndValuationtime'||t_ToFndValuationtime);

				Begin
					Select NVL(FC.Valuationtime,0)
					Into t_FrmFndValuationtime
					From FundCustomInfoTbl_Custom FC, FundDemographicsTbl FD
					Where Fc.FundID = Eachrec.fundid
					And FC.FundID = FD.FundID
					And FC.RuleeffectiveDate = FD.RuleeffectiveDate
					And FD.LatestRule<>0
					And FD.Once_Auth = 'Y'
					And FD.Record_Stat = 'O';
				Exception
					When No_Data_Found THEN
						dbg('No Records for Valuationtime in FundCustomInfoTbl_Custom for '||Eachrec.fundid);
						t_ToFndValuationtime :='00:00';
						t_FrmFndValuationtime :='00:00';
					When Others Then
						Dbg('Failed in Selecting Valuationtime in FundCustomInfoTbl_Custom for '||Eachrec.fundid);
						t_ToFndValuationtime:='00:00';
						t_FrmFndValuationtime :='00:00';
				End;
				Dbg('t_FrmFndValuationtime'||t_FrmFndValuationtime);
				If tSwitchLag = 0 And tPSLagOption = 'N' and tCalendarBasis is Null And tDateDerivationBasic is Null Then
					If (TO_DATE(NVL(t_ToFndValuationtime,'00:00'), 'HH24:MI') >= TO_DATE(NVL(t_FrmFndValuationtime,'00:00'), 'HH24:MI')) Then
					DBG('IT SHOULD WORK');
					l_utdtxn04.v_consolidatedtxntbl.orderreceiveddate := eachrec.orderreceiveddate;
					l_utdtxn04.v_consolidatedtxntbl.orderreceivedtime := eachrec.orderreceivedtime;
					END IF;
				END IF;
			--Chandrakanth@UAT/1095 Changes 13-JUL-20 Starts
			--END IF;
			ELSE
				l_utdtxn04.v_consolidatedtxntbl.orderreceiveddate := eachrec.orderreceiveddate;
				l_utdtxn04.v_consolidatedtxntbl.orderreceivedtime := eachrec.orderreceivedtime;
			END IF;
			--Chandrakanth@UAT/1095 Changes 13-JUL-20 Ends
			--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint31:: UKTA-14951 :: Sri Tatini :: 16-DEC-2019 :: Starts
			pkgtransactionbll_custom.PkgPSSkipValidation := False;
			Dbg('Eachrec.SubscriptionFundID :'||Eachrec.SubscriptionFundID);
			Dbg('tPseudoSwitchDetailsTbl.SubscriptionPriceDate : '||tPseudoSwitchDetailsTbl.SubscriptionPriceDate);
			Dbg('Eachrec.fundid :'||Eachrec.fundid);
			Dbg('Eachrec.FromPriceDate :'||Eachrec.FromPriceDate);
			If l_count = 1 and l_count1 = 1 Then
				Select count(1)
					Into tDeferredCount_f
				From ManagerBoxUpdateTbl_Custom 
				Where FundID = Eachrec.fundid
				And ManagerBoxDate = Eachrec.FromPriceDate 
				And ManagerBox_Status = 'DEFERRED'
				;
				Select count(1)
					Into tDeferredCount_t
				From ManagerBoxUpdateTbl_Custom 
				Where FundID = Eachrec.SubscriptionFundID
				And ManagerBoxDate = tPseudoSwitchDetailsTbl.SubscriptionPriceDate 
				And ManagerBox_Status = 'DEFERRED'
				;
				If tDeferredCount_f > 0 or tDeferredCount_t > 0 Then 
					Dbg('Setting  PkgPSSkipValidation to true as one of the box is defferred ~ tDeferredCount_f :'||tDeferredCount_f||'~ tDeferredCount_t :'||tDeferredCount_t);
					pkgtransactionbll_custom.PkgPSSkipValidation := True;
				End If; 
			End If;
			--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint31:: UKTA-14951 :: Sri Tatini :: 16-DEC-2019 :: Ends 
			--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint16: UKTA-9234 :: Bikrant Amrit :: 12-June-2019 :: Ends
			SELECT DefaultSourceID, DistributorInstallation
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
			--INTO     tconsolidatedtxntblrec.SourceID, tDistributorInstallation
			  INTO l_utdtxn04.v_consolidatedtxntbl.SourceID, tDistributorInstallation
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
			  FROM DefaultsTbl
			 WHERE FPKey = ipModuleID;

			dbg('tDistributorInstallation b4 IF :' || tDistributorInstallation);

			IF tDistributorInstallation = 0 THEN
				tDistributorInstallation := 0;
				--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
				spCmnCheckClientCtry('AFSSPECIFIC', tAFSspecific, ipModuleID);
				IF tAFSspecific = 0 THEN
					SELECT COUNT(*)
					  INTO tDistributorInstallation
					  FROM ModuleProfileSyn
					 WHERE AgentCode = (SELECT EntityID
										  FROM TxnIntermediaryTbl
										 WHERE TransactionNumber = EachRec.TransactionNumber
										   AND EntityType = 'A'
										   AND FromOrToLeg = 'F')
					   AND InstallType = 'D';
					--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
					--Prathish@AFS-LIVE5.10/284 - 12-Nov-2005 - Start
				ELSE
					SELECT COUNT(*)
					  INTO tDistributorInstallation
					  FROM AFSServicedAgents
					 WHERE EntityID = (SELECT EntityID
										 FROM TxnIntermediaryTbl
										WHERE TransactionNumber = EachRec.TransactionNumber
										  AND EntityType = 'A'
										  AND FromOrToLeg = 'F');
				END IF; --Prathish@AFS-LIVE5.10/284 - 12-Nov-2005 - End
				--Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
				dbg('tDistributorInstallation  :' || tDistributorInstallation);
			ELSE
				tDistributorInstallation := 0;
			END IF;
			--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23:: UKTA-11782 :: Jesmin :: 05-Sep-2019 :: Starts
				spCmnCheckClientCtry('UKRDRAPPL', tUKRDRAppl, pkgGlobal.ModuleId);
				BEGIN
					SELECT RDRApplicable INTO t_RDRApplicable FROM RDRParameters; 
				EXCEPTION
					WHEN NO_DATA_FOUND THEN 
						t_RDRApplicable := 'N';
					WHEN OTHERS THEN
						t_RDRApplicable := 'N';
				END;
				IF tUKRDRAppl <> 0 AND t_RDRApplicable<> 'N' THEN 
					BEGIN
						SELECT SwitchInTxnCategory 
						INTO l_utdtxn04.v_ConsolidatedTxnTbl.TxnCategory 
						--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23:: Internal Fix-UKTA-11782 :: Jesmin :: 09-Sep-2019 :: Starts
						--FROM SwitchRefTbl_Custom
						FROM PseudoSwitchDetailsTbl_Custom
						--WHERE TransactionNumber = EachRec.TransactionNumber;
						WHERE ReferenceNumber = EachRec.TransactionNumber;
						--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23:: Internal Fix-UKTA-11782 :: Jesmin :: 09-Sep-2019 :: Ends
						Dbg('l_utdtxn04.v_ConsolidatedTxnTbl.TxnCategory ==>'||l_utdtxn04.v_ConsolidatedTxnTbl.TxnCategory);
					EXCEPTION 
						WHEN NO_DATA_FOUND THEN 
						Dbg('l_utdtxn04.v_ConsolidatedTxnTbl.TxnCategory ==>'||l_utdtxn04.v_ConsolidatedTxnTbl.TxnCategory);
						WHEN OTHERS THEN 
						Dbg('l_utdtxn04.v_ConsolidatedTxnTbl.TxnCategory ==>'||l_utdtxn04.v_ConsolidatedTxnTbl.TxnCategory);
					END;
				END IF;
			--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23:: UKTA-11782 :: Jesmin :: 05-Sep-2019 :: Ends
			IF tDistributorInstallation = 0 THEN
				--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS- UAT5.5/151 - 10-Jun-2004 - End)
				/* First fill the reference number AND intermediary variables */
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016    --"tconsolidatedtxntblrec" is replaced by "l_utdtxn04.v_consolidatedtxntbl"
				l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber := EachRec.TransactionNumber;
				l_utdtxn04.v_consolidatedtxntbl.TransactionNumber	:= NULL;	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #821/#825 :: Salonee :: 12-Jul-2016

				l_utdtxn04.v_consolidatedtxntbl.AgentCode  := EachRec.AgentCode;
				l_utdtxn04.v_consolidatedtxntbl.BranchCode := EachRec.BranchCode;

				l_utdtxn04.v_consolidatedtxntbl.FundID       := EachRec.SubscriptionFundID;
				l_utdtxn04.v_consolidatedtxntbl.UnitHolderID := EachRec.UnitHolderID;

				l_utdtxn04.v_consolidatedtxntbl.AcknowledgementPrinted := -1;
				l_utdtxn04.v_consolidatedtxntbl.ConfirmationPrinted    := -1;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--l_utdtxn04.v_consolidatedtxntbl.countupdateserial                := 0;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1558 :: Jaspreet :: 8-August-2016 :: Start
				--l_utdtxn04.v_consolidatedtxntbl.Mod_No := 0;
				l_utdtxn04.v_consolidatedtxntbl.Mod_No := 1;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1558 :: Jaspreet :: 8-August-2016 :: End
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
				l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate := tTransactionDate; --Vazeem@HSBC FCIS6.3/180
				/* call to check Holiday OR not */
				spFMGGetCalendarDetails
				(
				 l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate,
				 1, --ipnumberofdayspre
				 1, --ipnumberofdaysnext
				 ipModuleID,
				 tHoliday,
				 tPreviousWorkDate,
				 tNextWorkDate,
				 opErrorCode,
				 opErrorMsg,
				 l_utdtxn04.v_ConsolidatedTxnTbl.FundID,
				 'F'
				);
				IF opErrorCode <> 'I-SUCCESS' THEN
					RAISE BODExcep;
				END IF;
				IF tHoliday <> 0 THEN
					l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate := tNextWorkDate;
				END IF;
				Dbg ('Transaction Date is :' || l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate);
				SELECT 	MAX (RuleEffectiveDate)
				INTO 	tRuleEffectiveDate
				FROM 	FundDemoGraphicsTbl
				WHERE 	FundID 				= l_utdtxn04.v_ConsolidatedTxnTbl.FundID
				AND 	RuleEffectiveDate 	<= l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate;
				tBlnIsMergerTxn := FALSE;
				pkgTransaction_h_Custom.pkgMergerTransactionType := NULL;
				BEGIN
				--FCIS R7 - #ITR-165 - Vibha Start
				/*
					SELECT	NULL
					INTO	strDummy
				*/
					SELECT	ActionDate
					INTO	p_Action_Date
					FROM	CorporateActionsUHSuccessTbl
					WHERE	TransactionNumber 	= EachRec.TransactionNumber
					AND		ActionType			= 'M'
					AND		ROWNUM				= 1;
					tBlnIsMergerTxn := TRUE;
					Dbg ('it is fund merger txn');
					Dbg('p_Action_Date:'||p_Action_Date);
				--FCIS R7 - #ITR-165 - Vibha End
					pkgTransaction_h_Custom.pkgMergerTransactionType := 'PS';
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						IF EachRec.ReferenceNumber = 'FUNDMERGER' THEN
							tBlnIsMergerTxn := TRUE;
							Dbg ('it is fund merger txn');
						END IF;
				END;
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				--Vasuki@AFS-UAT5.5/424 On 01/Sep/2004 Start    *AFS Retro * 06-dec-2004>>
				--tconsolidatedtxntblrec.Remarks                                := 'Pseudo Switch';
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Starts
				IF EACHREC.REFTYPE = 'RP' THEN
					 l_utdtxn04.v_consolidatedtxntbl.REMARKS := 'Portfolio Readjustment Txn';
				ELSE
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Ends
					l_utdtxn04.v_consolidatedtxntbl.Remarks := NULL;
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Starts
				END IF;
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Ends
				--Vasuki@AFS-UAT5.5/424 On 01/Sep/2004 End  *AFS Retro * 06-dec-2004<<
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
				tRemarks := l_utdtxn04.v_ConsolidatedTxnTbl.Remarks;
				IF tBlnIsMergerTxn THEN
					IF tFundID <> EachRec.SubScriptionFundID THEN
						tFundID := EachRec.SubScriptionFundID;
						BEGIN
							SELECT	TxnRemarks
							INTO	tRemarks
							FROM	CorporateActionsDetTbl_Custom
							WHERE	OldFundID 	= EachRec.FundID
							AND		NewFundID	= EachRec.SubScriptionFundID
							--FCIS R7 - #ITR-165 - Vibha Start
							--AND		ActionDate	= EachRec.TransactionDate 
							AND		ActionDate	= p_Action_Date
							--FCIS R7 - #ITR-165 - Vibha End
							AND		ActionType	= 'M';

							SELECT	MergerParentRatio, MergerResultantRatio
							INTO	tMergerParentRatio, tMergerResultantRatio
							FROM	CorporateActionsDetailTbl
							WHERE	OldFundID 	= EachRec.FundID
							AND		NewFundID	= EachRec.SubScriptionFundID
							--FCIS R7 - #ITR-165 - Vibha Start
							--AND		ActionDate	= EachRec.TransactionDate
							AND		ActionDate	= p_Action_Date
							--FCIS R7 - #ITR-165 - Vibha End
							AND		ActionType	= 'M';
							--FCIS_12.4.0.0.0$HSBCHK_R17 :: Sathiss :: Correction :: 24-Jul-2020 :: Start
							-- SELECT	ExchangeRateDate
							-- INTO	pkgTransaction_h_Custom.pkgExchangeRateDate
							SELECT	NVL (ExchangeRateDate,l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate)
									,ExchangeRateSource
							INTO	pkgTransaction_h_Custom.pkgExchangeRateDate
									,tExchangeRateSource
							--FCIS_12.4.0.0.0$HSBCHK_R17 :: Sathiss :: Correction :: 24-Jul-2020 :: End
							FROM	CorporateActionsMasterTbl
							WHERE	FundID 		= EachRec.SubScriptionFundID
							--FCIS R7 - #ITR-165 - Vibha Start
							--AND		ActionDate	= EachRec.TransactionDate
							AND		ActionDate	= p_Action_Date
							--FCIS R7 - #ITR-165 - Vibha End
							AND		ActionType	= 'M';
							
							SELECT	NoOfDecimalsForUnits, RoundOffTruncateUnits
							INTO	tNoOfDecimalsForUnits, tRoundOffTruncate
							FROM	TxnProcessingRulesTbl
							WHERE	FundID				= l_utdtxn04.v_ConsolidatedTxnTbl.FundID
							AND		RuleEffectiveDate	= tRuleEffectiveDate
							AND		TransactionType		= '02';
							IF tNoOfDecimalsForUnits IS NULL THEN
								SELECT	NoOfDecimalsForUnits, RoundOffTruncate
								INTO	tNoOfDecimalsForUnits, tRoundOffTruncate
								FROM	SharesCharacteristicsTbl
								WHERE	FundID				= l_utdtxn04.v_ConsolidatedTxnTbl.FundID
								AND		RuleEffectiveDate	= tRuleEffectiveDate;
							END IF;
							
							--Tarun@HSBC UAT/408 Changes 21-Aug-2018 Start
							--Transaction Remarks only getting assigned to 1st Merger PS In
							t_TxnMergerRemarks := tRemarks;
							t_MergerExchangeRateDate := pkgTransaction_h_Custom.pkgExchangeRateDate;
							--Tarun@HSBC UAT/408 Changes 21-Aug-2018 End
						EXCEPTION
							WHEN NO_DATA_FOUND THEN
								opErrorCode   := 'E-MERGERECNOTFOUND';
								opErrorNumber := 'Record Not Found For Fund Merger - CorporateActions';
								RAISE BODExcep;
							WHEN OTHERS THEN
								--NULL;
								Dbg('Inside exception...'||SQLERRM);
						END;
					--Tarun@HSBC UAT/408 Changes 21-Aug-2018 Start
					ELSIF tFundID = EachRec.SubScriptionFundID THEN
						tRemarks := t_TxnMergerRemarks;
						pkgTransaction_h_Custom.pkgExchangeRateDate := t_MergerExchangeRateDate;
					--Tarun@HSBC UAT/408 Changes 21-Aug-2018 End
					--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
					ELSE
						Dbg('Inside Else');
					--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends							
					END IF;
					--FCIS_12.4.0.0.0$HSBCHK_R17 :: Sathiss :: Correction :: 24-Jul-2020 :: Start
					-- hence as part of R13 release enabling null value so during out txn gen time
					-- ExchangeRateSourceID, ExchangeRateDate would be blank/defaulted with other value in PseudoSwitchDetailsTbl
					-- so calculating exchange rate once again
					--Harish@UAT/1229 Changes 10-SEP-20 Starts
					BEGIN
					--Harish@UAT/1229 Changes 10-SEP-20 Ends
					SELECT	FundBaseCurrency
					INTO	tSwitchOutFBC
					FROM	FundDemographicsTbl
					WHERE	FundID		= EachRec.FundID
					AND		LatestRule 	<> 0
					;
					SELECT	FundBaseCurrency
					INTO	tSwitchInFBC
					FROM	FundDemographicsTbl
					WHERE	FundID		= EachRec.SubScriptionFundID
					AND		LatestRule 	<> 0
					;
					--Harish@UAT/1229 Changes 10-SEP-20 Starts
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							DBG('OFSHK In NO_DATA_FOUND EXCEPTION. Failed to get data from FUNDDEMOGRAPHICSTBL');
							DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
							DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);						
						WHEN OTHERS THEN
							DBG('OFSHK In OTHERS EXCEPTION. Failed to get data from FUNDDEMOGRAPHICSTBL');
							DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
							DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);
					END;					
					--Harish@UAT/1229 Changes 10-SEP-20 Ends
					tExchangeRateApplied := 1;
					--Harish@UAT/1229 Changes 10-SEP-20 Starts
					Dbg('OFSHK Pre tSwitchOutFBC: '||tSwitchOutFBC);					
					Dbg('OFSHK Pre tSwitchInFBC: '||tSwitchInFBC);					
					Dbg('OFSHK Pre tExchangeRateSource: '||tExchangeRateSource);	
					Dbg('OFSHK Pre pkgTransaction_h_Custom.pkgExchangeRateDate: '||pkgTransaction_h_Custom.pkgExchangeRateDate);
					Dbg('OFSHK Pre l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate: '||l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate);
					Dbg('OFSHK Pre tKeyString: '||tKeyString);

					Dbg('OFSHK Pre tExchangeRateApplied: '||tExchangeRateApplied);					
					Dbg('OFSHK Pre tAmtApplied: '||tAmtApplied);	
					Dbg('OFSHK Pre tEuroEquivalent: '||tEuroEquivalent);	
					Dbg('OFSHK Pre tRateType: '||tRateType);	
					Dbg('OFSHK Pre tBuySRCSerialNo: '||tBuySRCSerialNo);	
					Dbg('OFSHK Pre tSellSRCSerialNo: '||tSellSRCSerialNo);	
					Dbg('OFSHK Pre tDerivedSRCSerialNo: '||tDerivedSRCSerialNo);
					Dbg('OFSHK Pre tErrorCode: '||tErrorCode);						
					Dbg('OFSHK Pre tErrorNumber: '||tErrorNumber);	
					Dbg('OFSHK Pre tErrorDesc: '||tErrorDesc);	
					Dbg('OFSHK Pre tErrorProc: '||tErrorProc);
					--Harish@UAT/1229 Changes 10-SEP-20 Ends					
					CASE WHEN tSwitchOutFBC <> tSwitchInFBC THEN
						pkgMCcy.spCalcExchAmt
						(
						 tSwitchOutFBC,
						 tSwitchInFBC,
						 tExchangeRateSource,
						 1,
						 TRUE,
						 NVL (pkgTransaction_h_Custom.pkgExchangeRateDate,l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate),
						 NVL (pkgTransaction_h_Custom.pkgExchangeRateDate,l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate),
						 'E',
						 tKeyString,
						 'SYSTEM',
						 tExchangeRateApplied,
						 tAmtApplied,
						 tEuroEquivalent,
						 tRateType,
						 tBuySRCSerialNo,
						 tSellSRCSerialNo,
						 tDerivedSRCSerialNo,
						 tErrorCode,
						 tErrorNumber,
						 tErrorDesc,
						 tErrorProc
						);
					--Harish@UAT/1229 Changes 10-SEP-20 Starts
					Dbg('OFSHK Post tSwitchOutFBC: '||tSwitchOutFBC);					
					Dbg('OFSHK Post tSwitchInFBC: '||tSwitchInFBC);					
					Dbg('OFSHK Post tExchangeRateSource: '||tExchangeRateSource);	
					Dbg('OFSHK Post pkgTransaction_h_Custom.pkgExchangeRateDate: '||pkgTransaction_h_Custom.pkgExchangeRateDate);
					Dbg('OFSHK Post l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate: '||l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate);
					Dbg('OFSHK Post tKeyString: '||tKeyString);
					
					Dbg('OFSHK Post tExchangeRateApplied: '||tExchangeRateApplied);					
					Dbg('OFSHK Post tAmtApplied: '||tAmtApplied);	
					Dbg('OFSHK Post tEuroEquivalent: '||tEuroEquivalent);	
					Dbg('OFSHK Post tRateType: '||tRateType);	
					Dbg('OFSHK Post tBuySRCSerialNo: '||tBuySRCSerialNo);	
					Dbg('OFSHK Post tSellSRCSerialNo: '||tSellSRCSerialNo);	
					Dbg('OFSHK Post tDerivedSRCSerialNo: '||tDerivedSRCSerialNo);
					Dbg('OFSHK Post tErrorCode: '||tErrorCode);						
					Dbg('OFSHK Post tErrorNumber: '||tErrorNumber);	
					Dbg('OFSHK Post tErrorDesc: '||tErrorDesc);	
					Dbg('OFSHK Post tErrorProc: '||tErrorProc);
					--Harish@UAT/1229 Changes 10-SEP-20 Ends						
						IF tBuySRCSerialNo IS NOT NULL THEN
							tPseudoSwitchDetailsTbl.ExchangeRateSerialNo := tBuySRCSerialNo;
						ELSE
							tPseudoSwitchDetailsTbl.ExchangeRateSerialNo := tSellSRCSerialNo;
						END IF;
						tPseudoSwitchDetailsTbl.ExchangeRateApplied := tExchangeRateApplied;
					ELSE
						tstrDummy := NULL;
					END CASE;
					tPseudoSwitchDetailsTbl.SubscriptionSourceID := tExchangeRateSource;
					Dbg ('tExchangeRateApplied : ' || tExchangeRateApplied);
					Dbg ('tExchangeRateSource : ' || tExchangeRateSource);
					--FCIS_12.4.0.0.0$HSBCHK_R17 :: Sathiss :: Correction :: 24-Jul-2020 :: End
					l_utdtxn04.v_ConsolidatedTxnTbl.Remarks							:= tRemarks;
					l_utdtxn04.v_ConsolidatedTxnTbl.FXDealDate						:= pkgTransaction_h_Custom.pkgExchangeRateDate;
					l_utdtxn04.v_ConsolidatedTxnTbl.FXValueDate						:= pkgTransaction_h_Custom.pkgExchangeRateDate;
					l_utdtxn04.v_ConsolidatedTxnTbl.SourceID						:= tPseudoSwitchDetailsTbl.SubscriptionSourceID;
					l_utdtxn04.v_ConsolidatedTxnTbl.SettlementDate 					:= l_utdtxn04.v_ConsolidatedTxnTbl.TransactionDate;
					l_utdtxn04.v_ConsolidatedTxnTbl.DealingDate 					:= l_utdtxn04.v_consolidatedtxntbl.TransactionDate;
					l_utdtxn04.v_ConsolidatedTxnTbl.ExchangeRateApplied 			:= tPseudoSwitchDetailsTbl.ExchangeRateApplied;
					l_utdtxn04.v_ConsolidatedTxnTbl.ExchangeRateSerialNo          	:= tPseudoSwitchDetailsTbl.ExchangeRateSerialNo;
					l_utdtxn04.v_ConsolidatedTxnTbl.ExchangeRateOverriden         	:= tPseudoSwitchDetailsTbl.ExchangeRateOverriden;
					l_utdtxn04.v_ConsolidatedTxnTbl.ExchangeRateOveriddenSerialNo 	:= tPseudoSwitchDetailsTbl.ExchangeRateOverriddenSerialNo;
					--Manisha : HSBC R6 : Start 
					--l_utdtxn04.v_ConsolidatedTxnTbl.OverrideExchangeRate 			:= tPseudoSwitchDetailsTbl.OverrideExchangeRate;
					--Tarun@HSBC UAT/469 Changes 23-Oct-2018 Start
					--Kernel defaulting value as N and valid value N or Y
					--IF NVL(tPseudoSwitchDetailsTbl.OverrideExchangeRate,0) = 1 THEN
					IF NVL(tPseudoSwitchDetailsTbl.OverrideExchangeRate,'N') = 'Y' THEN
					--Tarun@HSBC UAT/469 Changes 23-Oct-2018 End
						l_utdtxn04.v_ConsolidatedTxnTbl.OverrideExchangeRate 			:= 'Y';
					ELSE
						l_utdtxn04.v_ConsolidatedTxnTbl.OverrideExchangeRate 			:= 'N';
					END IF;

					--Tarun@HSBC UAT/469 Changes 23-Oct-2018 End
					--Manisha : HSBC R6 : End
					l_utdtxn04.v_TransactionFeeTbl.TransactionFee := 0;						
					----- 
					-- for 02-PS inflow, also we need to check whether cut off is excluding or not....
					-------------
				END IF;
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
				--Hari@Blore GL Enhancements 16/01/2006 Start
				--tconsolidatedtxntblrec.RefType                                := 'PS';
				l_utdtxn04.v_consolidatedtxntbl.RefType := EachRec.RefType;
				--Hari@Blore GL Enhancements 16/01/2006 End
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				/*
                tconsolidatedtxntblrec.MakerId                                   := 'SYSTEM';
                tconsolidatedtxntblrec.MakerDate                                 := ipAppDate;
                */
				l_utdtxn04.v_consolidatedtxntbl.Maker_ID       := 'SYSTEM';
				--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sandhya Mupparaju :: FCIS14.4 Upgrade ::30-Sep-2020 :: Start
                --l_utdtxn04.v_consolidatedtxntbl.Maker_Dt_Stamp := ipAppDate;
                l_utdtxn04.v_consolidatedtxntbl.Maker_Dt_Stamp := FN_MNTSTAMP;
                --FCIS_12.4.0.0.0$HSBCHK_R18 :: Sandhya Mupparaju :: FCIS14.4 Upgrade ::30-Sep-2020 :: End
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				--Vasuki@AFS-UAT5.5/424 On 01/Sep/2004 Start    *AFS Retro * 06-dec-2004>>
				--tconsolidatedtxntblrec.CheckerId                              := 'SYSTEM';
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				/*
                tconsolidatedtxntblrec.CheckerId                                 := 'SYSTEMAU';
                --Vasuki@AFS-UAT5.5/424 On 01/Sep/2004 End  *AFS Retro * 06-dec-2004<<
                tconsolidatedtxntblrec.CheckerDate                                 := ipAppDate;
                */
				l_utdtxn04.v_consolidatedtxntbl.Checker_ID       := 'SYSTEMAU';
				--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sandhya Mupparaju :: FCIS14.4 Upgrade ::30-Sep-2020 :: Start
                --l_utdtxn04.v_consolidatedtxntbl.Checker_Dt_Stamp := ipAppDate;
                l_utdtxn04.v_consolidatedtxntbl.Checker_Dt_Stamp := FN_MNTSTAMP;
                --FCIS_12.4.0.0.0$HSBCHK_R18 :: Sandhya Mupparaju :: FCIS14.4 Upgrade ::30-Sep-2020 :: End
				l_utdtxn04.v_consolidatedtxntbl.Auth_Stat		 := 'A'; --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1519 :: Salonee :: 28-Jul-2016
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				l_utdtxn04.v_consolidatedtxntbl.SentToRegistrar        := 0;
				l_utdtxn04.v_consolidatedtxntbl.AcknowledgementPrinted := 0; --salonee <TODO> confused why repleated
				l_utdtxn04.v_consolidatedtxntbl.ConfirmationPrinted    := 0;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--tconsolidatedtxntblrec.countupdateserial                      := 0;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1558 :: Jaspreet :: 8-August-2016 :: Start
				--l_utdtxn04.v_consolidatedtxntbl.Mod_No := 0;
				l_utdtxn04.v_consolidatedtxntbl.Mod_No := 1;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1558 :: Jaspreet :: 8-August-2016 :: End
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End

				l_utdtxn04.v_consolidatedtxntbl.SentToRegistrar := 0;
				l_utdtxn04.v_consolidatedtxntbl.TransactionMode := 'A';
				--Tarun@HSBC UAT/381 Changes 05-Jul-2018 Start
				--l_utdtxn04.v_consolidatedtxntbl.ModuleID        := ipModuleID;
				l_utdtxn04.v_consolidatedtxntbl.ModuleID        := NVL(EachRec.ModuleID,ipModuleID);
				--Tarun@HSBC UAT/381 Changes 05-Jul-2018 End
				l_utdtxn04.v_consolidatedtxntbl.UHIDOrRefNo     := 'U';

				--Sushree HSBC FCIS6.2 UAT/123 on 07/12/2006 start
				--Vazeem@HSBC FCIS6.2 UAT/123 On 01-Jun-2006 Start --Commented the SELECT below.
				/* ---------- Get The Source ID  --------*/
				--SELECT DefaultSourceID
				--into tconsolidatedtxntblrec.SourceID
				--FROM DefaultsTbl
				--WHERE FPKey = ipModuleID;
				--Vazeem@HSBC FCIS6.2 UAT/123 On 01-Jun-2006 End
				--Sushree HSBC FCIS6.2 UAT/123 on 07/12/2006 End
				dbg('---------------1---------------');
				l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden := NULL;
				l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate  := 'N';
				l_utdtxn04.v_consolidatedtxntbl.BrokerCode            := NULL;
				l_utdtxn04.v_consolidatedtxntbl.ParentBrokerCode      := NULL;
				l_utdtxn04.v_consolidatedtxntbl.ToFundID              := NULL;
				l_utdtxn04.v_consolidatedtxntbl.ToUnitholderID        := NULL;

				l_utdtxn04.v_consolidatedtxntbl.PercentApplied := NULL;
				l_utdtxn04.v_consolidatedtxntbl.DateAlloted    := NULL;
				l_utdtxn04.v_consolidatedtxntbl.UnitsAlloted   := NULL;
				l_utdtxn04.v_consolidatedtxntbl.UnitsConfirmed := NULL;
				l_utdtxn04.v_consolidatedtxntbl.UnitsRejected  := NULL;
				l_utdtxn04.v_consolidatedtxntbl.AmountRejected := NULL;

				l_utdtxn04.v_consolidatedtxntbl.GrossOrNet := 'G';

				l_utdtxn04.v_consolidatedtxntbl.GrossAmtInFBCcy       := NULL;
				l_utdtxn04.v_consolidatedtxntbl.NetAmtInFBCcy         := NULL;
				l_utdtxn04.v_consolidatedtxntbl.SettlementAmtInTxnCcy := NULL;
				l_utdtxn04.v_consolidatedtxntbl.Issued                := 0;
				l_utdtxn04.v_consolidatedtxntbl.CertReqd              := 0;
				l_utdtxn04.v_consolidatedtxntbl.SingleCert            := 0;
				l_utdtxn04.v_consolidatedtxntbl.ToSingleCert          := NULL;
				--Vazeem@HSBC FCIS6.5 UAT/2509 Start
				--tconsolidatedtxntblrec.CommunicationMode                         := 'DI';
				l_utdtxn04.v_consolidatedtxntbl.CommunicationMode := EachRec.CommunicationMode;
				--Vazeem@HSBC FCIS6.5 UAT/2509 End
				l_utdtxn04.v_consolidatedtxntbl.PolicyNumber    := EachRec.PolicyNumber;
				l_utdtxn04.v_consolidatedtxntbl.ProductID       := EachRec.ProductID;
				l_utdtxn04.v_consolidatedtxntbl.CIFNumber       := EachRec.CIFNumber;
				l_utdtxn04.v_consolidatedtxntbl.tocifnumber     := NULL;
				l_utdtxn04.v_consolidatedtxntbl.provisionalflag := NULL;
				--Raman Starts Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
				--tconsolidatedtxntblrec.PaymentRemarks                         := NULL;
				--tconsolidatedtxntblrec.ThirdPartyPaymentReference             := NULL;
				--tconsolidatedtxntblrec.ThirdPartyAddress                      := NULL;
				--tconsolidatedtxntblrec.ThirdPartyAddressLine1                 := NULL;
				--tconsolidatedtxntblrec.ThirdPartyAddressLine2                    := NULL;
				--tconsolidatedtxntblrec.ThirdPartyAddressLine3                 := NULL;
				--tconsolidatedtxntblrec.ThirdPartyAddressLine4                 := NULL;
				--tconsolidatedtxntblrec.ThirdPartyZipCode                      := NULL;
				--tconsolidatedtxntblrec.ThirdPartyUSState                      := NULL;
				--tconsolidatedtxntblrec.thirdpartystate                        := NULL;
				--tconsolidatedtxntblrec.ThirdPartyCountryCode                  := NULL;
				--tconsolidatedtxntblrec.ThirdPartyBICCode                      := NULL;
				--Raman Ends Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
				l_utdtxn04.v_consolidatedtxntbl.LOIApplicable        := 0;
				l_utdtxn04.v_consolidatedtxntbl.Enricher             := NULL;
				l_utdtxn04.v_consolidatedtxntbl.EnrichDate           := NULL;
				l_utdtxn04.v_consolidatedtxntbl.EnrichChecker        := NULL;
				l_utdtxn04.v_consolidatedtxntbl.EnrichCheckerDate    := NULL;
				l_utdtxn04.v_consolidatedtxntbl.SettlementAmtInFBCcy := NULL;
				--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
				IF tPriceCurrencyParam <> 0 THEN
					l_utdtxn04.v_consolidatedtxntbl.SettlementAmtInPRCcy := NULL;
				END IF;
				--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
				l_utdtxn04.v_consolidatedtxntbl.WithdrawMoneyPayable := NULL;
				l_utdtxn04.v_consolidatedtxntbl.IraLiquidationInd    := NULL;
				l_utdtxn04.v_consolidatedtxntbl.TransactionSubType   := 1;
				--Jaison@HSBC FCIS6.5 UAT/2896 - Start
				BEGIN
					SELECT 1
					  INTO l_utdtxn04.v_consolidatedtxntbl.TransactionSubType
					  FROM UnitholderFundTbl
					 WHERE UnitHolderID = EachRec.UnitHolderID
					   AND FundID = EachRec.SubscriptionFundID
					   AND UnitBalance + BlockedUnits + ProvisionalUnits > 0;
				EXCEPTION
				    WHEN NO_DATA_FOUND THEN
			        l_utdtxn04.v_consolidatedtxntbl.TransactionSubType := 0;
					WHEN OTHERS THEN
						l_utdtxn04.v_consolidatedtxntbl.TransactionSubType := 0;
				END;
				--Jaison@HSBC FCIS6.5 UAT/2896 - End
				l_utdtxn04.v_consolidatedtxntbl.ProductTransaction    := 'U';
				l_utdtxn04.v_consolidatedtxntbl.CheckNumber           := NULL;
				l_utdtxn04.v_consolidatedtxntbl.EntityType            := NULL;
				l_utdtxn04.v_consolidatedtxntbl.EntityID              := NULL;
				l_utdtxn04.v_consolidatedtxntbl.DealNumber            := NULL;
				l_utdtxn04.v_consolidatedtxntbl.OldDealNumber         := NULL;
				l_utdtxn04.v_consolidatedtxntbl.DeliveryOption        := 'R';
				l_utdtxn04.v_consolidatedtxntbl.UnitTrackingIndicator := 1;

				l_utdtxn04.v_consolidatedtxntbl.ExchangeRateStatus        := 'C';
				l_utdtxn04.v_consolidatedtxntbl.ExchRateEnricher          := NULL;
				l_utdtxn04.v_consolidatedtxntbl.ExchRateEnrichDate        := NULL;
				l_utdtxn04.v_consolidatedtxntbl.ExchRateEnrichChecker     := NULL;
				l_utdtxn04.v_consolidatedtxntbl.ExchRateEnrichCheckerDate := NULL;
				--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
				--Mangleeswaran@AFS CR104 17-Oct-2006 Start
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				l_utdtxn04_Custom.v_constxncustom.InternalRefCode   := EachRec.InternalRefCode;
				l_utdtxn04_Custom.v_constxncustom.CampaignCode      := EachRec.CampaignCode;
				l_utdtxn04_Custom.v_constxncustom.NotionalTxn       := '0';
				l_utdtxn04_Custom.v_constxncustom.TOBID             := EachRec.TOBID;
				l_utdtxn04_Custom.v_constxncustom.SubscriptionTOBID := EachRec.SubscriptionTOBID;
				--FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes starts
				--Team code maintained from switch transaction screen should be defaulted to switch in transaction generated as well
				l_utdtxn04_Custom.v_constxncustom.TeamCode := EachRec.TeamCode;
				--FCIS_12.4.0.0.0$HSBCHK_R10.4 - Keerthi :: Static Data :: changes ends
				l_utdtxn04_Custom.v_constxncustom.CLASSIFY_INFLOW_MONEY := EachRec.CLASSIFY_INFLOW_MONEY;
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
				-- l_utdtxn04_Custom.v_constxncustom.UnitType := EachRec.UnitType;
				IF tBlnIsMergerTxn THEN
					--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: 12-Jul-2019 Starts
					--fetching parkingmoneyapplicable field from fund level
					BEGIN
						SELECT PARKMONEYAPP,
							   TPlusZeroMMFFund
						INTO   tParkMoneyApp,
							   tTPlusZeroMMFFund
						FROM   FundCustomInfoTbl_Custom a,
							   FundDemoGraphicsTbl b
						WHERE  a.FundID = b.FundID
						AND    a.RuleEffectiveDate = b.RuleEffectiveDate
						AND    a.FundID = EachRec.SubscriptionFundID
						AND    a.RuleEffectiveDate = tRuleEffectiveDate
						AND    b.LatestRule <> 0
						;
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							DBg('Inside no data found...');
							tParkMoneyApp 	  := 'N';
							tTPlusZeroMMFFund := 'N';
						WHEN OTHERS THEN
							DBg('Inside exception...');
							tParkMoneyApp 	  := 'N';
							tTPlusZeroMMFFund := 'N';
					END;
					Dbg('tParkMoneyApp ->'||tParkMoneyApp);
					Dbg('tTPlusZeroMMFFund ->'||tTPlusZeroMMFFund);
					IF tTPlusZeroMMFFund = 'Y' THEN
						IF  tParkMoneyApp ='Y' THEN
							l_utdtxn04_Custom.v_constxncustom.UnitType := EachRec.UnitType;
							l_utdtxn04.v_ConsolidatedTxnTbl.GrossOrNet := 'N';
						ELSE
							l_utdtxn04_Custom.v_ConsTxnCustom.UnitType := 'O';
							l_utdtxn04.v_ConsolidatedTxnTbl.GrossOrNet := 'N';
						END IF;
					Dbg('l_utdtxn04_Custom.v_ConsTxnCustom.UnitType ->'||l_utdtxn04_Custom.v_ConsTxnCustom.UnitType);	
					ELSE
					--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: 12-Jul-2019 Ends				
						l_utdtxn04_Custom.v_ConsTxnCustom.UnitType := 'O';
						l_utdtxn04.v_ConsolidatedTxnTbl.GrossOrNet := 'N';
					END IF;--FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: 12-Jul-2019
				ELSE		
					l_utdtxn04_Custom.v_constxncustom.UnitType := EachRec.UnitType;
				END IF;
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				--Mangleeswaran@AFS CR104  17-Oct-2006 End
				--Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
                
                --FCIS_12.4.0.0.0$HSBCHK_R18 :: Sandhya Mupparaju :: FCIS14.4 Upgrade ::30-Sep-2020 :: Start
                L_UTDTXN04.V_CONSOLIDATEDTXNTBL.ORDERRECDTIMEZONE			:=EACHREC.ORDERRECDTIMEZONE;
                L_UTDTXN04.V_CONSOLIDATEDTXNTBL.COMMUNICATIONMODE			:=EACHREC.COMMUNICATIONMODE;
                --FCIS_12.4.0.0.0$HSBCHK_R18 :: Sandhya Mupparaju :: FCIS14.4 Upgrade ::30-Sep-2020 :: End
                
				tFromFundBaseCcy := NULL;

				IF c_TxnCurrency%ISOPEN THEN
					CLOSE c_TxnCurrency;
				END IF;
				--FCIS_12.3.0.0.0$HSBCHK_R15 :: Shruti :: Average Cost ::02-Jun-2020 :: Starts
				dbg('EachRec.fundid for the given fund:'||EachRec.fundid);
				BEGIN
					SELECT HoldingUnitsInTBC
					INTO tHoldingUnitsInTBC
					FROM FundPreferenceHdrTbl_Custom  
					WHERE FundId = EachRec.fundid;
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						Dbg('No Holding Units in TBC for the given fund');
					WHEN OTHERS THEN
						Dbg('In others for Holding Units in TBC for the given fund');
				END;
				dbg('tHoldingUnitsInTBC for the given fund:'||tHoldingUnitsInTBC);
				dbg('EachRec.TransactionNumber for the given fund:'||EachRec.TransactionNumber);
				dbg('EachRec.UnitholderId for the given fund:'||EachRec.UnitholderId);
				BEGIN
					--Chandrakanth@UAT/1141 Changes 29-JUL-20 Starts
					--SELECT TransactionCurrency
					--INTO tTransactionCurrency
					SELECT TransactionCurrency,SubPaymentMode
					INTO tTransactionCurrency,tSubPaymentMode
					--Chandrakanth@UAT/1141 Changes 29-JUL-20 ends
					FROM ConsolidatedTxnTbl
					WHERE TransactionNumber = EachRec.TransactionNumber
					AND FundId = EachRec.fundid
					AND UnitholderId = EachRec.UnitholderId;
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						Dbg('No tTransactionCurrency for the given fund');
						--Chandrakanth@UAT/1113 Changes 20-JUL-20 Starts
						tTransactionCurrency := NULL;
						tSubPaymentMode := NULL;
						--Chandrakanth@UAT/1113 Changes 20-JUL-20 Ends
						
					WHEN OTHERS THEN
						Dbg('In others for tTransactionCurrency for the given fund');
						--Chandrakanth@UAT/1113 Changes 20-JUL-20 Starts
						tTransactionCurrency := NULL;
						tSubPaymentMode := NULL;
						--Chandrakanth@UAT/1113 Changes 20-JUL-20 Ends
				END;
				--Chandrakanth@UAT/1113 Changes 20-JUL-20 Starts
				BEGIN
					   
					SELECT AMCID
					INTO tAMCID
					FROM FundDemoGraphicsTbl
					WHERE FundID = EachRec.fundid
					AND Auth_Stat = 'A'
					AND LatestRule <> 0;
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						Dbg('No tAMCID for the given fund');
						tAMCID :=NULL;
					WHEN OTHERS THEN
						Dbg('In others for tAMCID for the given fund');
						tAMCID :=NULL;
				END;
				
				DBG('tAMCID=>' || tAMCID);
				--Chandrakanth@UAT/1113 Changes 20-JUL-20 ends
				dbg('TransactionCurrency for the given txn is:'||tTransactionCurrency);
				FOR EachCurr IN c_TxnCurrency(EachRec.FundID)
				LOOP
					IF tHoldingUnitsInTBC ='Y' Then
						tFromFundBaseCcy := tTransactionCurrency;
					ELSE
						tFromFundBaseCcy := EachCurr.FundBaseCurrency;
					END IF;
					DBG('tFromFundBaseCcy finally is:'||tFromFundBaseCcy);
					--FCIS_12.3.0.0.0$HSBCHK_R15 :: Shruti :: Average Cost ::02-Jun-2020 :: Ends
				END LOOP;

				IF c_TxnCurrency%ISOPEN THEN
					CLOSE c_TxnCurrency;
				END IF;

				/* SELECT transactionCurr on the basis of Subscription fund id */
				tToFundBaseCcy := NULL;

				FOR EachCurr IN c_TxnCurrency(l_utdtxn04.v_consolidatedtxntbl.FundID)
				LOOP
					tToFundBaseCcy := EachCurr.FundBaseCurrency;
				END LOOP;

				dbg('---------------2---------------tFromFundBaseCcy ' || tFromFundBaseCcy);
				--THIS IS IF NO DATA FOUND IN UHBankDetailsTbl START
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Starts
				IF l_utdtxn04.V_CONSOLIDATEDTXNTBL.REFTYPE <> 'RP' THEN
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Ends
					BEGIN
						/*SELECT *
						into tUHBankDetailsRec
						FROM UHBankDetailsTbl
						WHERE UnitHolderID = EachRec.UnitHolderID
						AND  authrejectstatus = 'A'
						AND  AccountCurrency = tFromFundBaseCcy
						AND  defaultdetails <> 0;*/

						--FCIS6.3 HSBC Recording Bank Details Sushree on 10/05/2006
						/*
						tUHBankDetailsRec := sfGetUHBankDetailsTbl(EachRec.UnitHolderID,
																   tFromFundBaseCcy,
																   l_utdtxn04.v_consolidatedtxntbl.FundID,
																   EachRec.TransactionType);
						*/
						--Chandrakanth@UAT/1113 Changes 20-JUL-20 Starts
						pkgCustomUtils_Custom.spCmnCheckClientCtryAMC('BSHKSPECIFIC',tAMCID,pkBSHKSPECIFIC);
						DBG('pkBSHKSPECIFIC=>' || pkBSHKSPECIFIC);
						IF NVL(pkBSHKSPECIFIC,0) <> 0 THEN
							tTxnCurrency := tTransactionCurrency;
						ELSE
							tTxnCurrency := tFromFundBaseCcy;
						END IF;
						DBG('tTxnCurrency');
						--Chandrakanth@UAT/1113 Changes 20-JUL-20 Ends
						tUHBankDetailsRec := sfGetUHBankDetails_h_Custom(EachRec.UnitHolderID,
																		--Chandrakanth@UAT/1113 Changes 20-JUL-20 Starts
																		tTxnCurrency,
																		--tFromFundBaseCcy,
																		--Chandrakanth@UAT/1113 Changes 20-JUL-20 Ends
																		l_utdtxn04.v_consolidatedtxntbl.FundID,
																		EachRec.TransactionType
																		,Null
																		,'T'
																		);
						--Sushree -End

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
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Starts
				ELSE
					PCOUNT := 0;
				END IF;
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Ends

				--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS- UAT5.5/151 - 10-Jun-2004 - Start)
				--This check is required since CPF transactions should be Transfer (Payment Mode)
				IF tAFSspecific <> 0 THEN
					--Vazeem@HSBC FCIS6.5 UAT/2094 20/8/2009
					IF sfIsCPFUnitholder(l_utdtxn04.v_consolidatedtxntbl.UnitHolderID, ipModuleID, tUHAccountType) THEN
						IF pCount = 0 THEN
							opErrorCode   := 'E-UHBANKDETAILS';
							opErrorMsg    := 'Default UH Bank Account does not exists for the Transaction Currency';
							opErrorTable  := 'UHBANKDETAILSTBL';
							opErrorNumber := 20054;
							pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
							RAISE BODExcep;
						END IF;
						--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
						--Prathish@AFS-LIVE5.10/234-CR42 - 13-Sep-2005 - Start
					ELSE
						pCount := 0;
						--Prathish@AFS-LIVE5.10/234-CR42 - 13-Sep-2005 - End
						--Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
					END IF;
					--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS- UAT5.5/151 - 10-Jun-2004 - End)
				END IF;

				dbg('---------------3---------------pCount ' || pCount);
				IF pCount > 0 THEN
					l_utdtxn04.v_consolidatedtxntbl.PaymentMode := 'T';
					--Raman Starts Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
					--tconsolidatedtxntblrec.ChequeNumber                       := NULL;
					--tconsolidatedtxntblrec.ChequeDate                         := NULL;
					l_utdtxn04.v_consolidatedtxntbl.ClearingDate := NULL;
					--tconsolidatedtxntblrec.DraweeBankCode                     := tUHBankDetailsRec.BankCode;
					tDraweeBankCode := tUHBankDetailsRec.BankCode;
					--tconsolidatedtxntblrec.DraweeBranchName                   := NULL;
					--tconsolidatedtxntblrec.TransferBranchCode                 := tUHBankDetailsRec.BranchCode;
					tTransferBranchCode := tUHBankDetailsRec.BranchCode;
					--tconsolidatedtxntblrec.TransferAccountType                := tUHBankDetailsRec.AccountType;
					tTransferAccountType := tUHBankDetailsRec.AccountType;
					--tconsolidatedtxntblrec.TransferAccountNumber              := tUHBankDetailsRec.AccountNumber;
					tTransferAccountNumber := tUHBankDetailsRec.AccountNumber;
					--tconsolidatedtxntblrec.TransferAccountCurrency            := tUHBankDetailsRec.AccountCurrency;
					tTransferAccountCurrency                       := tUHBankDetailsRec.AccountCurrency;
					l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode := 'T';
					--tconsolidatedtxntblrec.TransferAccountHolderName          := tUHBankDetailsRec.AccountName;
					tTransferAccountHolderName := tUHBankDetailsRec.AccountName;
					--tconsolidatedtxntblrec.transferreferencenumber            := NULL;
					l_utdtxn04.v_consolidatedtxntbl.PaymentStatus := 'A';
					--tconsolidatedtxntblrec.PaymentType                        := 'S';
					tPaymentType := 'S';
				ELSE
					--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
					IF tAFSspecific = 0 THEN
						--Prathish@AFS-LIVE5.10/234-CR42 - 13-Sep-2005

						l_utdtxn04.v_consolidatedtxntbl.PaymentMode := 'C';
						--tconsolidatedtxntblrec.ChequeNumber                       := NULL;
						--tconsolidatedtxntblrec.ChequeDate                         := NULL;
						l_utdtxn04.v_consolidatedtxntbl.ClearingDate := NULL;
						--tconsolidatedtxntblrec.DraweeBankCode                     := NULL;
						--tconsolidatedtxntblrec.DraweeBranchName                   := NULL;
						--tconsolidatedtxntblrec.TransferBranchCode                 := NULL;
						--tconsolidatedtxntblrec.TransferAccountType                := NULL;
						--tconsolidatedtxntblrec.TransferAccountNumber              := NULL;
						--tconsolidatedtxntblrec.TransferAccountCurrency            := NULL;
						l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode := 'C';
						--tconsolidatedtxntblrec.TransferAccountHolderName          := NULL;
						--tconsolidatedtxntblrec.transferreferencenumber            := NULL;
						l_utdtxn04.v_consolidatedtxntbl.PaymentStatus := 'A';
						--tconsolidatedtxntblrec.PaymentType                        := 'S';
						tDraweeBankCode          := NULL;
						tTransferBranchCode      := NULL;
						tTransferAccountType     := NULL;
						tTransferAccountNumber   := NULL;
						tTransferAccountCurrency := NULL;
						tPaymentType             := 'S';
						--Raman Ends Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
						--Gothandaraman Starts changes on 17-12-2004 FOR FCIS 5.10-9NT268 - UnSettled Trades
						--Prathish@AFS-LIVE5.10/234-CR42 - 13-Sep-2005 - Start
						--Additional change to CR42 to DEFAULT the below payment details
					ELSE
						l_utdtxn04.v_consolidatedtxntbl.PaymentMode := 'T';
						--tconsolidatedtxntblrec.ChequeNumber                       := NULL;
						--tconsolidatedtxntblrec.ChequeDate                         := NULL;
						l_utdtxn04.v_consolidatedtxntbl.ClearingDate := NULL;
						--tconsolidatedtxntblrec.DraweeBankCode                     := 'BKSGNABANK';
						--tconsolidatedtxntblrec.DraweeBranchName                   := NULL;
						--tconsolidatedtxntblrec.TransferBranchCode                 := 'BKSGNABANK';
						--tconsolidatedtxntblrec.TransferAccountType                := 'S';
						--tconsolidatedtxntblrec.TransferAccountNumber              := '9999999999';
						--tconsolidatedtxntblrec.TransferAccountCurrency            := tFromFundBaseCcy;
						l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode := 'T';
						--tconsolidatedtxntblrec.TransferAccountHolderName          := 'Not Available';
						--tconsolidatedtxntblrec.transferreferencenumber            := NULL;
						l_utdtxn04.v_consolidatedtxntbl.PaymentStatus := 'A';
						--tconsolidatedtxntblrec.PaymentType                        := 'T';
						tDraweeBankCode := 'BKSGNABANK';
						--Vazeem@HSBC FCIS6.5 UAT/2176 Start
						--tTransferBranchCode                                         := 'BKSGNABANK';
						tTransferBranchCode := 'BBSGNABANK';
						--Vazeem@HSBC FCIS6.5 UAT/2176 End
						tTransferAccountType     := 'S';
						tTransferAccountNumber   := '9999999999';
						tTransferAccountCurrency := tFromFundBaseCcy;
						--Malar@HSBC FCIS6.5 UAT/2562 Start
						--tPaymentType                                               := 'S';
						tPaymentType := 'T';
						--Malar@HSBC FCIS6.5 UAT/2562 End
						tTransferAccountHolderName := 'Not Available'; --Raja Retro FOR HSBC-SGP Migration
					END IF;
					--Prathish@AFS-LIVE5.10/234-CR42 - 13-Sep-2005 - End
					--Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<

					/*When the Redemption Transaction(Only FOR Pseudo Switch) in Not Settled ,
                    Linked To UnSettled Inflow of the Subscription Fund is YES AND
                    there exist no Unitholder Bank Details FOR the Fund Base Currency THEN for the
                    Subscription Txn(Due to Pseduo Switch),PaymentMode should be 'Transfer' with
                    Payment Status as 'InComplete' Else the Payment Mode should be 'Cash' AND Payment Status
                    as 'Complete'.*/

					dbg('Unitholder does not have any Bank Details for the Fund Base Currency');
					dbg('EachRec.SubscriptionFundID ' || EachRec.SubscriptionFundID);
					dbg('EachRec.TransactionNumber ' || EachRec.TransactionNumber);
					dbg('EachRec.FundID ' || EachRec.FundID);
					dbg('EachRec.UnitHolderID ' || EachRec.UnitHolderID);

					--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
					--Prathish@AFS-LIVE5.10/234-CR42 - 13-Sep-2005
					IF tAFSspecific = 0 THEN
						--Transaction should be unitized even when the outflow is unsettled...
						--Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
						/*Get the Linked to UnSettled Inflow Status FOR the Subscription Fund*/
						FOR eachTpr IN cur_TxnProcessingRules(EachRec.FundID)
						LOOP
							dbg('eachTpr.LinkToUnSettledInflows' || eachTpr.LinkToUnSettledInflows);
							tLinkedUnSettledInflow := eachTpr.LinkToUnSettledInflows;
						END LOOP;

						/*IF the Linked to UnSettled Inflows is Set to 'YES' AND Redemption Txn is not alloted THEN
                        Payment Mode should be Transfer AND the Payment Status must be 'InComplete'.
                        Else Payment Mode is Cash AND Payment Status is */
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

							/*If the Transaction is Settled('Y') then Payment Mode and Payment Status should be passed as Cash and Complete respy.
                            Else the Payment Mode and Payment Status should be passed as Transfer and Incomplete respy.*/

							IF tTxnSettled = 'N' THEN
								dbg('Inside the If Part --> i.e. Redemption Transaciton is Not Settled/Alloted');

								l_utdtxn04.v_consolidatedtxntbl.PaymentMode    := 'T';
								l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode := 'T';
								l_utdtxn04.v_consolidatedtxntbl.PaymentStatus  := 'I';
								--Raman Starts Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
								--tconsolidatedtxntblrec.PaymentType                    := 'S';
								tPaymentType := 'S';
								--Raman Ends Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
							END IF;
						END IF;
						--Gothandaraman Ends changes on 17-12-2004 FOR FCIS 5.10-9NT268 - UnSettled Trades
					END IF;
					--Prathish@AFS-LIVE5.10/234-CR42 - 13-Sep-2005--Raja Retro FOR HSBC-SGP Migration on  04-Sep-2008
				END IF;
				--THIS IS IF NO DATA FOUND IN UHBankDetailsTbl NET
				--Pranath@UAT/1238 Changes 14-SEP-20 Starts
				pkgCustomUtils_Custom.spCmnCheckClientCtryAMC('BSHKSPECIFIC',tAMCID,pkBSHKSPECIFIC);
				DBG('pkBSHKSPECIFIC=>' || pkBSHKSPECIFIC);
				--Pranath@UAT/1238 Changes 14-SEP-20 Ends
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
				IF tBlnIsMergerTxn THEN
					l_utdtxn04.v_ConsolidatedTxnTbl.TransactionMode := 'U';
					tUnitsApplied := EachRec.UnitsApplied * (tMergerResultantRatio/tMergerParentRatio);
					Dbg ('tUnitsApplied : ' || tUnitsApplied);
					spCmnRound
					(
					 tUnitsApplied,
					 tRoundOffTruncate,
					 tNoOfDecimalsForUnits,
					 NULL,
					 opErrorCode,
					 opErrorMsg,
					 opErrorNumber,
					 opErrorProc,
					 tUnitsApplied
					);
					l_utdtxn04.v_ConsolidatedTxnTbl.UnitsApplied := tUnitsApplied;
				ELSE
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
					--Raman Starts Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
					--tconsolidatedtxntblrec.TransactionCurrencyAmount        := EachRec.NetAmtInFBCcy;
					--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
					--Pranath@UAT/1238 Changes 14-SEP-20 Starts
					IF tPriceCurrencyParam = 0 AND NVL(pkBSHKSPECIFIC,0) = 0 THEN
					--Pranath@UAT/1238 Changes 14-SEP-20 Ends
						--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
						l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount := EachRec.SettlementAmtInFBCcy;
						--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
					   --Kernel FCIS_12.4.0.6.6 Patchset Changes 22-Oct-2018 Start
					   IF NVL(l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount,0) = 0 THEN
							DBG(' Transaction curreny amount of in leg is 0 ');
							RAISE TXNCCYAMTEXCP;
						END IF;
						--Kernel FCIS_12.4.0.6.6 Patchset Changes 22-Oct-2018 End
					ELSE
						--Pranath@UAT/1238 Changes 14-SEP-20 Starts
						IF tPriceCurrencyParam <> 0 THEN
						l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount := EachRec.SettlementAmtInPRCcy;
						END IF;
						--Pranath@UAT/1238 Changes 14-SEP-20 Ends
						--Pranath@UAT/1238 Changes 14-SEP-20 Starts
						IF NVL(pkBSHKSPECIFIC,0) <> 0 THEN
							DBG('BS SPECIFIC CHECK ENABLED SO ASSIGNING TransactionCurrencyAmount AS settlementamtintxnccy');
							l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount := EachRec.SettlementAmtInTXNccy;
						END IF;						
						IF NVL(l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount,0) = 0 THEN
							DBG(' Transaction curreny amount of in leg is 0 ');
							RAISE TXNCCYAMTEXCP;
						END IF;
						--Pranath@UAT/1238 Changes 14-SEP-20 Ends
						DBG('l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount -->'||l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount);
					END IF;
					--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
				END IF; /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018*/
				--Raman Ends Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
				
				--FCIS_12.3.0.0.0$HSBCHK_R15 :: Shruti :: Average Cost ::02-Jun-2020 :: Starts
				dbg('before !! l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied :'||l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied);
				dbg('before !! l_utdtxn04.v_consolidatedtxntbl.ExchangeRateStatus :'||l_utdtxn04.v_consolidatedtxntbl.ExchangeRateStatus);
				dbg('before !! l_utdtxn04.v_consolidatedtxntbl.FxDealDate :'||l_utdtxn04.v_consolidatedtxntbl.FxDealDate);
				BEGIN
					SELECT ExchangeRateApplied, ExchangeRateStatus, FxDealDate
					INTO tExchangeRateApplied, tExchangeRateStatus, tFxDealDate
					FROM ConsolidatedTxnTbl
					WHERE TransactionNumber = EachRec.TransactionNumber
					AND FundId = EachRec.fundid
					AND UnitholderId = EachRec.UnitholderId;
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						Dbg('No tTransactionCurrency for the given fund');
					WHEN OTHERS THEN
						Dbg('In others for tTransactionCurrency for the given fund');
				END;
				
				dbg('tFromFundBaseCcy for the given fund:'||tFromFundBaseCcy);
				dbg('tExchangeRateApplied for the given fund:'||tExchangeRateApplied);
				dbg('tExchangeRateStatus for the given fund:'||tExchangeRateStatus);
				dbg('tFxDealDate for the given fund:'||tFxDealDate);
				IF tHoldingUnitsInTBC = 'Y' THEN
					l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied := tExchangeRateApplied;
					l_utdtxn04.v_consolidatedtxntbl.ExchangeRateStatus := tExchangeRateStatus;
					l_utdtxn04.v_consolidatedtxntbl.FxDealDate := tFxDealDate;
				ELSE
					dbg('let it be as it is');
				END IF;
				--Chandrakanth@UAT/1113 Changes 20-JUL-20 Starts
				--Pranath@UAT/1238 Changes 14-SEP-20 Starts
				--MOVED ABOVE
				--pkgCustomUtils_Custom.spCmnCheckClientCtryAMC('BSHKSPECIFIC',tAMCID,pkBSHKSPECIFIC);
				--Pranath@UAT/1238 Changes 14-SEP-20 Ends
				DBG('pkBSHKSPECIFIC=>' || pkBSHKSPECIFIC);
				DBG('tTransactionCurrency=>' || tTransactionCurrency);
				IF NVL(pkBSHKSPECIFIC,0) <> 0 THEN
					DBG('Assigning the Switch Out Txn Currency to the Switch IN Txn Currency');
					l_utdtxn04.v_consolidatedtxntbl.TransactionCurrency := tTransactionCurrency;
				ELSE
					dbg('else part');
				--Chandrakanth@UAT/1113 Changes 20-JUL-20 Ends
					l_utdtxn04.v_consolidatedtxntbl.TransactionCurrency := tFromFundBaseCcy;
				--Chandrakanth@UAT/1113 Changes 20-JUL-20 Starts
				END IF;
				--Chandrakanth@UAT/1113 Changes 20-JUL-20 Ends
				dbg('after !! l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied :'||l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied);
				dbg('after !! l_utdtxn04.v_consolidatedtxntbl.ExchangeRateStatus :'||l_utdtxn04.v_consolidatedtxntbl.ExchangeRateStatus);
				dbg('after !! l_utdtxn04.v_consolidatedtxntbl.FxDealDate :'||l_utdtxn04.v_consolidatedtxntbl.FxDealDate);
				--FCIS_12.3.0.0.0$HSBCHK_R15 :: Shruti :: Average Cost ::02-Jun-2020 :: Ends

				--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
				IF tPriceCurrencyParam <> 0 THEN
					l_utdtxn04.v_consolidatedtxntbl.PriceCurrency := tFromFundBaseCcy;
				END IF;
				--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
				l_utdtxn04.v_consolidatedtxntbl.FromFundPriceBasis := EachRec.subscriptionpricebasis;
				l_utdtxn04.v_consolidatedtxntbl.ToFundPriceBasis   := NULL;
				l_utdtxn04.v_consolidatedtxntbl.TransactionType    := '02';

				--AG/PWT-UT/016 27/12/2004 start
				l_utdtxn04.v_consolidatedtxntbl.BaseCost := NULL;
				--AG/PWT-UT/016 27/12/2004 end

				--fcis 6.2 internal cgt @ policy level changes start
				l_utdtxn04.v_consolidatedtxntbl.ToPolicyNumber := NULL;
				--fcis 6.2 internal cgt @ policy level changes end
				
				--Chandrakanth@UAT/1141 Changes 29-JUL-20 Starts
				IF l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode <> tSubPaymentMode THEN
					DBG('HERECK');
					l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode := tSubPaymentMode;
				END IF;
				--Chandrakanth@UAT/1141 Changes 29-JUL-20 ends
				/* Get The Transaction Date */
				--Soujanya, FCIS 6.3 OMIA GAPS OMIA/PWT/006,23-MAR-2006 Start
				--Start Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
				--Vazeem@HSBC FCIS 6.5 UAT/1056 Start
				--tconsolidatedtxntblrec.TransactionDate                                 := EachRec.SettlementDate;
				-- l_utdtxn04.v_consolidatedtxntbl.TransactionDate := tTransactionDate; --Vazeem@HSBC FCIS6.3/180
				--Vazeem@HSBC FCIS 6.5 UAT/1056 End
				--tconsolidatedtxntblrec.TransactionDate                                 := tPrevworkingdate;
				--End Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
				--Raja Start Retro FOR HSBC-SGP Migration on 02-Sep-2008 <<
				--Narmada @AFS-LIVE5.10/CR90(328) On 07/Apr/2006 Start    >>
				dbg('-----------Before opening c_Pseudosub----------------');
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanmay :: 12-Oct-2017 :: IUT#262::STARTS THE CURSOR WAS MOVED UP
				/*
				IF c_Pseudosub%ISOPEN THEN
					CLOSE c_Pseudosub;
				END IF;

				OPEN c_Pseudosub(EachRec.SubscriptionFundID, EachRec.TransactionNumber);

				FETCH c_Pseudosub
					INTO tPseudoSwitchDetailsTbl;
				--Anil@AFS-LIVE5.10/489 on 25-Feb-2007 Start    >>
				--skip only current transction
				--EXIT WHEN c_Pseudosub%NOTFOUND;

				IF c_Pseudosub%NOTFOUND THEN
					opErrorCode   := 'E-NOTFOUND';
					opErrorMsg    := 'Pseudo Switch Details Are Not Found FOR The Transction:' || EachRec.TransactionNumber;
					opErrorNumber := 20037;
					opErrorProc   := 'spFmgGenPseudoSwitch_h_Custom';
					pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
					CLOSE c_Pseudosub;
					RAISE BODExcep;
				END IF;
				*/
				--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanmay :: 12-Oct-2017 :: IUT#262::ENDS THE CURSOR WAS MOVED UP
				--Anil@AFS-LIVE5.10/489 on 25-Feb-2007 End      <<
				--tconsolidatedtxntblrec.TransactionDate                              :=  tPseudoSwitchDetailsTbl.SubscriptionPriceDate;
				l_utdtxn04.v_consolidatedtxntbl.FromPriceDate := tPseudoSwitchDetailsTbl.SubscriptionPriceDate;
				dbg('--------l_utdtxn04.v_consolidatedtxntbl.FromPriceDate-------------' || l_utdtxn04.v_consolidatedtxntbl.FromPriceDate);
				--Narmada @AFS-LIVE5.10/CR90(328) On 07/Apr/2006 End    <<
				--Raja End   Retro FOR HSBC-SGP Migration on 02-Sep-2008 <<

				--Prathish@AFS-LIVE5.7/644 - 28-Dec-2004 - Start
				--Soujanya, FCIS 6.3 OMIA GAPS OMIA/PWT/006,23-MAR-2006 Start
				--Vazeem@HSBC FCIS6.1 UT#49 On 18-Feb-2006 Start
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
				-- IF tPseudoCmnPriceDt <> 0 THEN
				IF tPseudoCmnPriceDt <> 0 AND NOT tBlnIsMergerTxn THEN
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
					--Vazeem@HSBC FCIS6.1 UT#49 On 18-Feb-2006 End
					--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-LIVE5.7/644 - 28-Dec-2004 - Start)
					--Anil Start Retro FOR HSBC-SGP Migration on 02-Sep-2008    >>
					--Subscription price date can be overriden at transaction level for valid price dates.
					--hence commenting below code....Price date should always be subscription price date
					--tconsolidatedtxntblrec.FromPriceDate := EachRec.FromPriceDate;
					--Anil End Retro FOR HSBC-SGP Migration on 02-Sep-2008  <<
					spFMGGetCalendarDetails(l_utdtxn04.v_consolidatedtxntbl.FromPriceDate --ipappdate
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
						opErrorCode   := 'E-PRCDATE';
						opErrorMsg    := 'Common Price Date cannot be derived for the non-daily frequency funds with different price days/calendar basis';
						opErrorNumber := '90142';
						opErrorProc   := 'spFmgGenPseudoSwitch_h_Custom';
						pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
					END IF;
					--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-LIVE5.7/644 - 28-Dec-2004 - End)
				END IF; --Vazeem@HSBC FCIS6.1 UT#49 On 18-Feb-2006
				dbg('---------------4---------------');
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018
				-- existing Transaction Date holiday code has been moved above
				*/


				--sushree FCIS6.5 Luxembourg Lot 2 FLEXCUBE V.IS 6.5.0.0.HSBCHK.8.0 start
				IF tCurrencyOfExpression IS NULL THEN
					spCmnCheckClientCtry('CCYOFEXPRESSION', tCurrencyOfExpression, ipModuleId);
				END IF;

				IF tCurrencyOfExpression <> 0 THEN
					BEGIN
						SELECT COEEnabled
						  INTO tCOEEnabled
						  FROM FundDemoGraphicsTbl
						 WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
						 /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start
						   AND RuleEffectiveDate = (SELECT MAX(RuleeffectiveDate)
													  FROM FundDemoGraphicsTbl
													 WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
													   AND Ruleeffectivedate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate
														  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
														  --AND     AuthType             = 'A'
													   AND Auth_Stat = 'A'
													--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
													)
						 */
							AND RuleEffectiveDate = tRuleEffectiveDate
							/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
							--AND AuthType ='A';
							AND Auth_Stat = 'A';
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
					EXCEPTION
					    WHEN NO_DATA_FOUND THEN
			                tCOEEnabled := 'N';	
						WHEN OTHERS THEN
							tCOEEnabled := 'N';
					END;

					--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
					IF tPriceCurrencyParam = 0 THEN
						--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
						IF tCOEEnabled = 'Y' THEN
							BEGIN
								SELECT 1 AS COEApplied
								  INTO tCOEApplied
								--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
								--FROM     FundPriceCurrencytbl
								  FROM FundPriceCurrencyHdrtbl
								--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
								 WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
								 /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start
								   AND RuleEffectiveDate = (SELECT MAX(RuleeffectiveDate)
															  FROM FundDemoGraphicsTbl
															 WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
															   AND Ruleeffectivedate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate
																  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
																  --AND     AuthType             = 'A'
															   AND Auth_Stat = 'A'
															--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
															)
								 */
									AND RuleEffectiveDate = tRuleEffectiveDate
									/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
									--AND AuthType ='A'    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
								    AND CurrencyCode = l_utdtxn04.v_consolidatedtxntbl.TransactionCurrency;
							EXCEPTION
							    WHEN NO_DATA_FOUND THEN
			                        tCOEApplied := 0;
								WHEN OTHERS THEN
									tCOEApplied := 0;
							END;
						END IF;
						--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
					ELSE
						IF tCOEEnabled = 'Y' THEN
							BEGIN
								SELECT 1 AS COEApplied
								  INTO tCOEApplied
								  FROM FundPriceCurrencyHdrtbl
								 WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
								 /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start
								   AND RuleEffectiveDate = (SELECT MAX(RuleeffectiveDate)
															  FROM FundDemoGraphicsTbl
															 WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
															   AND Ruleeffectivedate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate
																  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
																  --AND     AuthType             = 'A'
															   AND Record_Stat = 'O'
															   AND Once_Auth = 'Y'
															--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
															)
								 */
									AND RuleEffectiveDate = tRuleEffectiveDate
									/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
									--AND AuthType ='A'    -- FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
								    AND CurrencyCode = l_utdtxn04.v_consolidatedtxntbl.PriceCurrency;
							EXCEPTION
							   WHEN NO_DATA_FOUND THEN
			                       tCOEApplied := 0;
								WHEN OTHERS THEN
									tCOEApplied := 0;
							END;
						END IF;
					END IF;
					--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
				ELSE
					tCOEApplied := 0;
				END IF;
				--sushree FCIS6.5 Luxembourg Lot 2 FLEXCUBE V.IS 6.5.0.0.HSBCHK.8.0 end
				--Sushree HSBC FCIS6.2 UAT/123 on 07/12/2006 start
				--Vazeem@HSBC FCIS6.2 UAT/123 On 01-Jun-2006 Start
				--Commented the IF Below, coz these things are done again in the below LOOP
				/*SELECT Transaction amount based on transaction AND subscription fund curr AND exchange rate */
				/*IF tFromFundBaseCcy <> tToFundBaseCcy THEN
                    dbg('tFromFundBaseCcy :' || tFromFundBaseCcy);
                    dbg('tToFundBaseCcy :' || tToFundBaseCcy);
                    dbg('tconsolidatedtxntblrec.SourceID :' ||tconsolidatedtxntblrec.SourceID);
                    dbg('EachRec.NetAmtInFBCcy :' ||EachRec.NetAmtInFBCcy);
                    --Raman Starts Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
                    dbg('EachRec.SettlementAmtInFBCcy :' ||EachRec.SettlementAmtInFBCcy);
                    --Raman Ends Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373

                    IF tblnRoundTruncate THEN
                      dbg('TRUE:');
                    ELSE
                      dbg('FALSE:');
                    END IF;

                    dbg('tconsolidatedtxntblrec.TransactionDate :' ||tconsolidatedtxntblrec.TransactionDate);
                    dbg('ipAppDate :' || ipAppDate);

                    PkgMCcyBatch.spCalcExchAmt
                                        (      tFromFundBaseCcy,
                                               tToFundBaseCcy,
                                               tconsolidatedtxntblrec.SourceID,
                                               --Raman Starts Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
                                               --EachRec.NetAmtInFBCcy,
                                               EachRec.SettlementAmtInFBCcy,
                                               --Raman Ends Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
                                               tblnRoundTruncate,
                                               tconsolidatedtxntblrec.TransactionDate,
                                               ipAppDate,
                                               'E',
                                               tKeyString, --  ipKeyString
                                               'SYSTEM',
                                               tconsolidatedtxntblrec.EXCHANGERATEAPPLIED,
                                               tconsolidatedtxntblrec.AMOUNTAPPLIED, --This will be calculated below...
                                               tconsolidatedtxntblrec.EUROEQUIVALENT,
                                               tstrRateType,
                                               tstrBuySRCSerialNo,
                                               tstrSellSRCSerialNo,
                                               tstrDerivedSRCSerialNo,
                                               opErrorCode,
                                               opErrorNumber,
                                               opErrorMsg,
                                               tstrErrorProc);

                    IF opErrorCode <> 'I-SUCCESS' THEN
                      dbg('Error during call to PkgMCcyBatch.spCalcExchAmt');
                      dbg('Error Code Is :' || opErrorCode);
                      dbg('Error Msg Is  :' || opErrorMsg);
                      RAISE BODExcep;
                    END IF;

                    dbg('Str Rate TYPE :' || tstrRateType);
                    dbg('tstrBuySRCSerialNo :' || tstrBuySRCSerialNo);
                    dbg('tstrSellSRCSerialNo :' ||tstrSellSRCSerialNo);
                    dbg('tstrDerivedSRCSerialNo :' ||tstrDerivedSRCSerialNo);

                    IF tstrRateType = 'B' THEN
                      tconsolidatedtxntblrec.EXCHANGERATESERIALNO := tstrBuySRCSerialNo;
                    ELSIF tstrRateType = 'S' THEN
                      tconsolidatedtxntblrec.EXCHANGERATESERIALNO := tstrSellSRCSerialNo;
                    ELSIF tstrRateType = 'D' THEN
                      tconsolidatedtxntblrec.EXCHANGERATESERIALNO := tstrDerivedSRCSerialNo;
                    END IF;

                    --Raman Starts Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
                    dbg('The Settlement Amount is :'||EachRec.SettlementAmtInFBCcy);
                    --Raman Ends Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
                    dbg('The Net Amount is :'||EachRec.NetAmtInFBCcy);
                    dbg('The Exchange Rate is :'||tconsolidatedtxntblrec.EXCHANGERATEAPPLIED);
                    dbg('The Amount Applied is:'||tconsolidatedtxntblrec.AMOUNTAPPLIED);
                    dbg('The Euro Equivlent is:'||tconsolidatedtxntblrec.EUROEQUIVALENT);
                    dbg('The Exchange rate serial no :'||tconsolidatedtxntblrec.EXCHANGERATESERIALNO);

                ELSE*/
				--sushree FCIS6.5 Luxembourg Lot 2 FLEXCUBE V.IS 6.5.0.0.HSBCHK.8.0 start
				--IF tFromFundBaseCcy = tToFundBaseCcy THEN
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
				-- IF tFromFundBaseCcy = tToFundBaseCcy OR tCOEApplied <> 0 THEN
				IF NOT tBlnIsMergerTxn AND (tFromFundBaseCcy = tToFundBaseCcy OR tCOEApplied <> 0) THEN
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
					--sushree FCIS6.5 Luxembourg Lot 2 FLEXCUBE V.IS 6.5.0.0.HSBCHK.8.0 end
					--Vazeem@HSBC FCIS6.2 UAT/123 On 01-Jun-2006 End
					--Sushree HSBC FCIS6.2 UAT/123 on 07/12/2006 End
					dbg('---------------5---------------');
					l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED := 1;
					--Raman Starts Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
					--tConsolidatedTxnTblRec.AMOUNTAPPLIED                            := EachRec.NetAmtInFBCcy;
					--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
					--Pranath@UAT/1238 Changes 14-SEP-20 Starts			
					IF tPriceCurrencyParam = 0 AND NVL(pkBSHKSPECIFIC,0) = 0 THEN
					--Pranath@UAT/1238 Changes 14-SEP-20 Ends
						--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
						l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := EachRec.SettlementAmtInFBCcy;
						--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
					ELSE
						--Pranath@UAT/1238 Changes 14-SEP-20 Starts
						IF tPriceCurrencyParam <> 0 THEN
						l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := EachRec.SettlementAmtInPRCcy;
						END IF;							
						IF NVL(pkBSHKSPECIFIC,0) <> 0 THEN
							l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := EachRec.settlementamtintxnccy;
						END IF;
						--Pranath@UAT/1238 Changes 14-SEP-20 Ends
					END IF;
					--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
					--Raman Ends Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
					l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT                := NULL;
					l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO          := NULL;
					l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden         := NULL;
					l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO := NULL;
				END IF;

				dbg('---------------6---------------');
				--AFS Retro Hari@Blore 28/11/2005(Moved the Settlement Date calculation below)
				/* Fill InterMediary Records */
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--"tTxnIntermediaryRecord" will be replaced by "l_utdtxn04.v_txnintermediarytbl"
				/*
                IF tTxnIntermediaryRecord.COUNT > 0 THEN
                    tTxnIntermediaryRecord.DELETE;
                END IF;
                */
				IF l_utdtxn04.v_txnintermediarytbl.COUNT > 0 THEN
					l_utdtxn04.v_txnintermediarytbl.DELETE;
				END IF;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End

				--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 Start)
				tAgentCode := NULL;
				--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 End)
				FOR eachintermidary IN (SELECT * FROM TxnIntermediaryTbl WHERE TransactionNumber = EachRec.TransactionNumber)
				LOOP
					pkCount := l_utdtxn04.v_txnintermediarytbl.COUNT + 1;

					l_utdtxn04.v_txnintermediarytbl(pkCount).TransactionNumber := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
					l_utdtxn04.v_txnintermediarytbl(pkCount).ReferenceNumber := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
					l_utdtxn04.v_txnintermediarytbl(pkCount).EntityID := eachintermidary.EntityID;
					l_utdtxn04.v_txnintermediarytbl(pkCount).EntityType := eachintermidary.EntityType;
					l_utdtxn04.v_txnintermediarytbl(pkCount).SplitPercentage := eachintermidary.SplitPercentage;
					l_utdtxn04.v_txnintermediarytbl(pkCount).FromOrToLeg := eachintermidary.FromOrToLeg;

					--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 Start)
					IF eachintermidary.EntityType = 'A' AND eachintermidary.FromOrToLeg = 'F' THEN
						tAgentCode := eachintermidary.EntityID;
					END IF;
					--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 End)
				END LOOP;
				/* Set The Setlement Date */
				--Vazeem@HSBC FCIS6.3 UAT/328 Start( Moved down after dealing date)
				/*spCmnGetSettlementDate(
                       tconsolidatedtxntblrec.UnitHolderID                    --ipUnitholderID
                      ,tconsolidatedtxntblrec.FundID                          --ipFundID
                      ,tconsolidatedtxntblrec.TransactionType                 --ipTransactionType
                      ,tconsolidatedtxntblrec.TransactionDate                 --ipTransactionDate
                      ,tconsolidatedtxntblrec.TransactionCurrency             --ipTransactionCurrency
                      --AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 Start)
                      --,tconsolidatedtxntblrec.AgentCode           --ipAgentCode
                      ,NVL(tAgentCode,tconsolidatedtxntblrec.AgentCode)
                      --AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.10/161 On 15/Aug/2005 End)
                      ,NULL                                                   --ipUHAccountType
                      ,tconsolidatedtxntblrec.ModuleID                        --ipModuleID
                      ,opErrorCode                                            --opErrorCode
                      ,opErrorNumber                                          --opErrorNumber
                      ,opErrorMsg                                             --opErrorMessage
                      ,tconsolidatedtxntblrec.SettlementDate                  --opSettlementDate
                     );


                IF opErrorCode <> 'I-SUCCESS' THEN
                    Raise BODExcep;
                END IF;
                  */
				--Vazeem@HSBC FCIS6.3 UAT/328 End
				dbg('---------------7---------------');
				/* Fill InterMediary Records */
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start
				-- above code filled the same
				IF l_utdtxn04.v_txnintermediarytbl.COUNT > 0 THEN
					l_utdtxn04.v_txnintermediarytbl.DELETE;
				END IF;
				dbg('---------------8---------------');

				FOR eachintermidary IN (SELECT * FROM TxnIntermediaryTbl WHERE TransactionNumber = EachRec.TransactionNumber)
				LOOP
					pkCount := l_utdtxn04.v_txnintermediarytbl.COUNT + 1;

					l_utdtxn04.v_txnintermediarytbl(pkCount).TransactionNumber := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
					l_utdtxn04.v_txnintermediarytbl(pkCount).ReferenceNumber := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
					l_utdtxn04.v_txnintermediarytbl(pkCount).EntityID := eachintermidary.EntityID;
					l_utdtxn04.v_txnintermediarytbl(pkCount).EntityType := eachintermidary.EntityType;
					l_utdtxn04.v_txnintermediarytbl(pkCount).SplitPercentage := eachintermidary.SplitPercentage;
					l_utdtxn04.v_txnintermediarytbl(pkCount).FromOrToLeg := eachintermidary.FromOrToLeg;
				END LOOP;
				FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
				/* Fill The Clearing Tbl Records */
				tClearingTblRec.TransactionNumber := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
				tClearingTblRec.ReferenceNumber   := l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
				tClearingTblRec.TransactionDate   := ipAppDate;
				--Raman Starts Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
				--tClearingTblRec.DraweeBankCode            := tconsolidatedtxntblrec.DraweeBankCode;
				--tClearingTblRec.DRAWEEBRANCHCODE          := tconsolidatedtxntblrec.TransferBranchCode;
				--tClearingTblRec.CHEQUECURRENCY            := tFromFundBaseCcy;

				--tClearingTblRec.ChequeNumber              := tconsolidatedtxntblrec.TransferAccountNumber;

				--tClearingTblRec.ChequeDate                := tConsolidatedTxnTblRec.ChequeDate;
				--tClearingTblRec.CHEQUEAMOUNT              := EachRec.NetAmtInFBCcy;
				--Raman Ends Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
				tClearingTblRec.ClearingDate   := l_utdtxn04.v_consolidatedtxntbl.ClearingDate;
				tClearingTblRec.CLEARINGSTATUS := NULL;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				/*
                tClearingTblRec.COUNTUPDATESERIAL             := 0;
                tClearingTblRec.MAKERID                       := 'SYSTEM';
                tClearingTblRec.MAKERDate                     := ipAppDate;
                */
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1558 :: Jaspreet :: 8-August-2016 :: Start
				--tClearingTblRec.Mod_No         := 0;
				tClearingTblRec.Mod_No         := 1;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1558 :: Jaspreet :: 8-August-2016 :: End
				tClearingTblRec.Maker_ID       := 'SYSTEM';
				tClearingTblRec.Maker_Dt_Stamp := ipAppDate;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				tClearingTblRec.AgentCode  := EachRec.AgentCode;
				tClearingTblRec.BranchCode := EachRec.BranchCode;
				--Raman Starts Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
				--tClearingTblRec.CREDITCARDREFNO           := NULL;
				--Raman Ends Changes on 13-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9

				dbg('---------------10---------------');

				--Shirish   18/12/2004 FCIS5.10 AFS Specific Pseudo Switch Details related changes Start
				SELECT NoOfDecimals, RoundOffTruncate INTO tToCcyNoOfDec, tToCcyRoundTrunc FROM CurrencyTbl WHERE CurrencyCode = tToFundBaseCcy;
				dbg('---------------11---------------');
				l_utdtxn04.v_overridereturnvaluestbl.DELETE;
				l_utdtxn04.v_derivedoverrideretvaltbl.DELETE;
				dbg(' EachRec.FundID, EachRec.TransactionNumber ' || EachRec.FundID || EachRec.TransactionNumber);

				--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
				--Narmada @AFS-LIVE5.10/CR90(328) On 07/Apr/2006 Start  >>
				--This is commented bcz CURSOR is opened above
				/*FOR EachSUB IN c_Pseudosub(EachRec.SubscriptionFundID,EachRec.TransactionNumber)
                LOOP
                dbg('COMING HERE ADDED BY MOHITH ');
                --AFS Retro Hari@Blore 28/11/2005(Anil@AFS-UAT5.10/57 on 28-Apr-2005 Start >>)
                --commented,since Pseudo Switch Load AND Derived Override
                --structures have been changed.
                /*spSetLoadOverRideData(EachSub.LoadId,
                EachSub.FundID,
                EachSub.ChangeType,
                EachSub.ChangeValue,
                'DEFGRP');
                spSetDeriveLoadOverrideData(EachSub.DerivedLoadID,
                                        EachSub.FundID,
                                        EachSub.LoadId,--Parent Load
                                        EachSub.DerChangeType,
                EachSub.DerChangeValue);*/

				--AFS Retro Hari@Blore 28/11/2005(Anil@AFS-UAT5.10/57 on 28-Apr-2005 End   <<)
				--Soujanya,FCIS 6.3, OMIA/IUT 26/05/2006 Start
				--AFS Retro Hari@Blore 28/11/2005(Anil@AFS-UAT5.10/65 on 07-May-2005 Start <<)
				--Anil@AFS-UAT5.10/65 on 07-May-2005 Start <<
				--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
				/*IF NVL(EachSUB.SubscriptionSourceId, '~') <> '~' THEN
                tConsolidatedTxnTblRec.SourceID := EachSUB.SubscriptionSourceId;
                END IF;
                IF tFromFundBaseCcy <> tToFundBaseCcy THEN
                IF EachSUB.OverrideExchangeRate = 'Y' THEN
                --AFS Retro Hari@Blore 28/11/2005(Anil@AFS-UAT5.10/65 on 07-May-2005 End   <<           )
                /*IF EachSUB.ExchangeRateStatus = 'C' THEN
                  tConsolidatedTxnTblRec.EXCHANGERATEAPPLIED              := EachSUB.EXCHANGERATEAPPLIED;
                  --tConsolidatedTxnTblRec.EUROEQUIVALENT                     := NULL;
                  tConsolidatedTxnTblRec.EXCHANGERATESERIALNO             := EachSUB.EXCHANGERATESERIALNO;
                  tConsolidatedTxnTblRec.ExchangeRateOverriden            := EachSUB.ExchangeRateOverriden;
                  tConsolidatedTxnTblRec.EXCHANGERATEOVERIDDENSERIALNO    := EachSUB.EXCHANGERATEOVERRIDDENSERIALNO;
                END IF;
                --Soujanya,FCIS 6.3, OMIA/IUT 26/05/2006 End
                --IF EachSUB.OverrideExchangeRate = 'Y' THEN    --Anil@AFS-UAT5.10/65 on 07-May-2005
                IF tToCcyRoundTrunc = 'R' THEN
                  --Raman Starts Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
                  --tConsolidatedTxnTblRec.AMOUNTAPPLIED := ROUND(EachSUB.EXCHANGERATEAPPLIED * EachRec.NetAmtInFBCcy, tToCcyNoOfDec);
                  --tConsolidatedTxnTblRec.AMOUNTAPPLIED := ROUND(EachSUB.EXCHANGERATEAPPLIED * EachRec.SettlementAmtInFBCcy, tToCcyNoOfDec);
                                                                tToCcyNoOfDec);
                  --Raman Ends Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
                ELSIF tToCcyRoundTrunc = 'T' THEN
                  --Raman Starts Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
                  --tConsolidatedTxnTblRec.AMOUNTAPPLIED := TRUNC(EachSUB.EXCHANGERATEAPPLIED * EachRec.NetAmtInFBCcy, tToCcyNoOfDec);
                  tConsolidatedTxnTblRec.AMOUNTAPPLIED := TRUNC(EachSUB.EXCHANGERATEAPPLIED * EachRec.SettlementAmtInFBCcy,tToCcyNoOfDec);
                  --Raman Ends Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
                END IF;
                --Soujanya,FCIS 6.3, OMIA/IUT 26/05/2006 Start

                IF EachSUB.ExchangeRateStatus = 'C' THEN
                  tConsolidatedTxnTblRec.EXCHANGERATEAPPLIED := EachSUB.EXCHANGERATEAPPLIED;
                  --tConsolidatedTxnTblRec.EUROEQUIVALENT                     := NULL;
                  tConsolidatedTxnTblRec.EXCHANGERATESERIALNO          := EachSUB.EXCHANGERATESERIALNO;
                  tConsolidatedTxnTblRec.ExchangeRateOverriden         := EachSUB.ExchangeRateOverriden;
                  tConsolidatedTxnTblRec.EXCHANGERATEOVERIDDENSERIALNO := EachSUB.EXCHANGERATEOVERRIDDENSERIALNO;
                END IF;
                tconsolidatedtxntblrec.OverrideExchangeRate := EachSUB.OverrideExchangeRate;
                --Soujanya,FCIS 6.3, OMIA/IUT 26/05/2006 End
                --sushree HSBC FCIS6.2 UAT/123 retro on 07/12/2006 start
                --Vazeem@HSBC FCIS6.2 UAT/123 On 01-Jun-2006 Start
                ELSE*/
				--Raja End Retro FOR HSBC-SGP Migration on  04-Sep-2008 <<
				--Anil@AFS-UAT5.10/65 on 07-May-2005 End   <<
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
				-- IF c_Pseudosub%ISOPEN THEN
				IF NOT tBlnIsMergerTxn AND c_Pseudosub%ISOPEN THEN
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
					IF NVL(tPseudoSwitchDetailsTbl.SubscriptionSourceId, '~') <> '~' THEN
						l_utdtxn04.v_consolidatedtxntbl.SourceID := tPseudoSwitchDetailsTbl.SubscriptionSourceId;
					END IF;

					--sushree FCIS6.5 Luxembourg Lot 2 FLEXCUBE V.IS 6.5.0.0.HSBCHK.8.0 start
					--IF tFromFundBaseCcy <> tToFundBaseCcy THEN
					IF tFromFundBaseCcy <> tToFundBaseCcy AND tCOEApplied = 0 THEN
						--sushree FCIS6.5 Luxembourg Lot 2 FLEXCUBE V.IS 6.5.0.0.HSBCHK.8.0 end
						--Manisha : HSBC R6 : IUT#360 :30-5-2018 : Start 
						--IF tPseudoSwitchDetailsTbl.OverrideExchangeRate = 'Y' THEN
						--Tarun@HSBC UAT/469 Changes 23-Oct-2018 Start
						--IF tPseudoSwitchDetailsTbl.OverrideExchangeRate = 1 THEN
						IF NVL(tPseudoSwitchDetailsTbl.OverrideExchangeRate,'N') = 'Y' THEN
						--Tarun@HSBC UAT/469 Changes 23-Oct-2018 End
						--Manisha : HSBC R6 : IUT#360 :30-5-2018 : End
							IF tPseudoSwitchDetailsTbl.ExchangeRateStatus = 'C' THEN
								dbg('OverrideExchangeRate Is YES So assigning-->tPseudoSwitchDetailsTbl values');
								l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED           := tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED;
								l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO          := tPseudoSwitchDetailsTbl.EXCHANGERATESERIALNO;
								l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden         := tPseudoSwitchDetailsTbl.ExchangeRateOverriden;
								l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO := tPseudoSwitchDetailsTbl.EXCHANGERATEOVERRIDDENSERIALNO;
							END IF;

							--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
							--Pranath@UAT/1238 Changes 14-SEP-20 Starts
							IF tPriceCurrencyParam = 0 AND NVL(pkBSHKSPECIFIC,0) = 0 THEN
							--Pranath@UAT/1238 Changes 14-SEP-20 Ends
								--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
								IF tToCcyRoundTrunc = 'R' THEN
									l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED *
																						   EachRec.SettlementAmtInFBCcy,
																						   tToCcyNoOfDec);
								ELSIF tToCcyRoundTrunc = 'T' THEN
									l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED *
																						   EachRec.SettlementAmtInFBCcy,
																						   tToCcyNoOfDec);
								--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
								ELSE
									Dbg('Inside Else');
								--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends																   
								END IF;
								--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
							ELSE
								--Pranath@UAT/1238 Changes 14-SEP-20 Starts
								IF tPriceCurrencyParam <> 0 THEN 
								--Pranath@UAT/1238 Changes 14-SEP-20 Ends
								IF tToCcyRoundTrunc = 'R' THEN
									l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED *
																						   EachRec.SettlementAmtInPRCcy,
																						   tToCcyNoOfDec);
								ELSIF tToCcyRoundTrunc = 'T' THEN
									l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED *
																						   EachRec.SettlementAmtInPRCcy,
																						   tToCcyNoOfDec);
								--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
								ELSE
									Dbg('Inside Else');
								--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends																   
								END IF;
								--Pranath@UAT/1238 Changes 14-SEP-20 Starts
								END IF;
								--Pranath@UAT/1238 Changes 14-SEP-20 Ends
								--Pranath@UAT/1238 Changes 14-SEP-20 Starts
								IF NVL(pkBSHKSPECIFIC,0) <> 0 THEN
									IF tToCcyRoundTrunc = 'R' THEN
										l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED *
																							EachRec.settlementamtintxnccy,
																							tToCcyNoOfDec);
									ELSIF tToCcyRoundTrunc = 'T' THEN
										l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED *
																							EachRec.settlementamtintxnccy,
																							tToCcyNoOfDec);
									ELSE
										Dbg('Inside Else');														   
									END IF;								
								END IF;
								--Pranath@UAT/1238 Changes 14-SEP-20 Ends
							END IF;
							--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End

							IF tPseudoSwitchDetailsTbl.ExchangeRateStatus = 'C' THEN
								l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED := tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED;
								--tConsolidatedTxnTblRec.EUROEQUIVALENT                             := NULL;
								l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO          := tPseudoSwitchDetailsTbl.EXCHANGERATESERIALNO;
								l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden         := tPseudoSwitchDetailsTbl.ExchangeRateOverriden;
								l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO := tPseudoSwitchDetailsTbl.EXCHANGERATEOVERRIDDENSERIALNO;
							END IF;
							--Manisha : HSBC R6 : IUT#360 :30-5-2018 : Start 
							--l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate :=  tPseudoSwitchDetailsTbl.OverrideExchangeRate;
							--Tarun@HSBC UAT/469 Changes 23-Oct-2018 Start
							--IF NVL(tPseudoSwitchDetailsTbl.OverrideExchangeRate,0) = 1 THEN
							IF NVL(tPseudoSwitchDetailsTbl.OverrideExchangeRate,'N') = 'Y' THEN
							--Tarun@HSBC UAT/469 Changes 23-Oct-2018 End
								l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate := 'Y';
							ELSE
								l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate := 'N';
							END IF;
							--Manisha : HSBC R6 : IUT#360 :30-5-2018 : End
						ELSE
							dbg('cbv l_utdtxn04.v_consolidatedtxntbl.SourceID:' || l_utdtxn04.v_consolidatedtxntbl.SourceID);
							--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
							--Pranath@UAT/1238 Changes 14-SEP-20 Starts
							--Pranath@UAT/1296 Changes 12-OCT-20 Starts
							--IF tPriceCurrencyParam = 0 AND NVL(pkBSHKSPECIFIC,0) = 0 THEN
							IF tPriceCurrencyParam = 0 AND NVL(pkBSHKSPECIFIC,0) = 0 AND NVL(l_utdtxn04.v_consolidatedtxntbl.SourceID,'~') <> 'IFDS' THEN
							--Pranath@UAT/1296 Changes 12-OCT-20 Ends
							--Pranath@UAT/1238 Changes 14-SEP-20 Ends
								--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
								--Kamal@UAT/1343 Changes 07-DEC-20 Starts
								-- PkgMCcyBatch.spCalcExchAmt(tFromFundBaseCcy,
								--PKGMCCY is called by kernel and exchange rate is getting updated later once
								--To get Correct exchange rate as per FXDealDate and FXValueDate, we need to pass these and call PKGMCCY 
								PKGMCCY.spCalcExchAmt(tFromFundBaseCcy,
								--Kamal@UAT/1343 Changes 07-DEC-20 Ends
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
														   tstrErrorProc
														   --Kamal@UAT/1343 Changes 07-DEC-20 Starts
														   --To get Correct exchange rate as per FXDealDate and FXValueDate, we need to pass these and call PKGMCCY
														   ,tPseudoSwitchDetailsTbl.FXDealDate
														   ,tPseudoSwitchDetailsTbl.FXValueDate
														   --Kamal@UAT/1343 Changes 07-Dec-20 Ends
														   );
								--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
							ELSE
								--Pranath@UAT/1238 Changes 14-SEP-20 Starts
								--Pranath@UAT/1296 Changes 12-OCT-20 Starts
								--IF tPriceCurrencyParam <> 0 THEN 
								IF tPriceCurrencyParam <> 0 AND NVL(l_utdtxn04.v_consolidatedtxntbl.SourceID,'~') <> 'IFDS' THEN
								--Pranath@UAT/1296 Changes 12-OCT-20 Ends
								--Pranath@UAT/1238 Changes 14-SEP-20 Ends
								--Kamal@UAT/1343 Changes 07-DEC-20 Starts
								-- PkgMCcyBatch.spCalcExchAmt(tFromFundBaseCcy,
								--PKGMCCY is called by kernel and exchange rate is getting updated later once
								--To get Correct exchange rate as per FXDealDate and FXValueDate, we need to pass these and call PKGMCCY 
								PKGMCCY.spCalcExchAmt(tFromFundBaseCcy,
								--Kamal@UAT/1343 Changes 07-DEC-20 Ends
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
														   tstrErrorProc
														   --Kamal@UAT/1343 Changes 07-DEC-20 Starts
														   --To get Correct exchange rate as per FXDealDate and FXValueDate, we need to pass these and call PKGMCCY
														   ,tPseudoSwitchDetailsTbl.FXDealDate
														   ,tPseudoSwitchDetailsTbl.FXValueDate
														   --Kamal@UAT/1343 Changes 07-DEC-20 Ends
														   );
								--Pranath@UAT/1238 Changes 14-SEP-20 Starts
								END IF;
								--Pranath@UAT/1238 Changes 14-SEP-20 Ends
								--Pranath@UAT/1238 Changes 14-SEP-20 Starts
								--Pranath@UAT/1296 Changes 12-OCT-20 Starts
								--IF NVL(pkBSHKSPECIFIC,0) <> 0 THEN
								--Harish@UAT/1321 Changes 11-NOV-20 Starts
								--Once FX is applied at out leg, FX is not required again at the IN leg.								
								--For BS, FX is always applied at one leg. In case of Unit based, FX will be at OUT leg. In case of Amount based, FX will be at IN leg.
								--FX should be derived at PSIN leg when FX is not applied at PSOUT leg.
								--IF NVL(pkBSHKSPECIFIC,0) <> 0 AND NVL(l_utdtxn04.v_consolidatedtxntbl.SourceID,'~') <> 'IFDS' THEN
								DBG('OFSHK tExchangeRateApplied (PSOUT fund): '||tExchangeRateApplied);
								IF NVL(pkBSHKSPECIFIC,0) <> 0 AND NVL(l_utdtxn04.v_consolidatedtxntbl.SourceID,'~') <> 'IFDS' AND NVL(tExchangeRateApplied,0) = 1 THEN
								DBG('OFSHK About to derive FX for PSIN leg.');
								Dbg('OFSHK - Pre tFromFundBaseCcy: '||tFromFundBaseCcy);					
								Dbg('OFSHK - Pre tToFundBaseCcy: '||tToFundBaseCcy);					
								Dbg('OFSHK - Pre l_utdtxn04.v_consolidatedtxntbl.SourceID: '||l_utdtxn04.v_consolidatedtxntbl.SourceID);	
								Dbg('OFSHK - Pre EachRec.settlementamtintxnccy: '||EachRec.settlementamtintxnccy);
								Dbg('OFSHK - Pre l_utdtxn04.v_consolidatedtxntbl.TransactionDate: '||l_utdtxn04.v_consolidatedtxntbl.TransactionDate);
								Dbg('OFSHK - Pre l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED: '||l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED);
								Dbg('OFSHK - Pre l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED: '||l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED);					
								Dbg('OFSHK - Pre l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT: '||l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT);													
								Dbg('OFSHK - Pre tstrRateType: '||tstrRateType);	
								Dbg('OFSHK - Pre tstrBuySRCSerialNo: '||tstrBuySRCSerialNo);	
								Dbg('OFSHK - Pre tstrSellSRCSerialNo: '||tstrSellSRCSerialNo);	
								Dbg('OFSHK - Pre tstrDerivedSRCSerialNo: '||tstrDerivedSRCSerialNo);								
								Dbg('OFSHK - Pre opErrorCode: '||opErrorCode);	
								Dbg('OFSHK - Pre opErrorNumber: '||opErrorNumber);
								Dbg('OFSHK - Pre opErrorMsg: '||opErrorMsg);						
								Dbg('OFSHK - Pre tstrErrorProc: '||tstrErrorProc);
								DBG('l_utdtxn04.v_consolidatedtxntbl.FXDealDate ::'||l_utdtxn04.v_consolidatedtxntbl.FXDealDate);
								DBG('l_utdtxn04.v_consolidatedtxntbl.FXValueDate ::'||l_utdtxn04.v_consolidatedtxntbl.FXValueDate);
								DBG('tPseudoSwitchDetailsTbl.FXValueDate ::'||tPseudoSwitchDetailsTbl.FXValueDate);
								DBG('tPseudoSwitchDetailsTbl.FXDealDate ::'||tPseudoSwitchDetailsTbl.FXDealDate);
								
								--Harish@UAT/1321 Changes 11-NOV-20 Ends
								--Pranath@UAT/1296 Changes 12-OCT-20 Ends
								--Kamal@UAT/1343 Changes 07-DEC-20 Starts
								-- PkgMCcyBatch.spCalcExchAmt(tFromFundBaseCcy,
								--PKGMCCY is called by kernel and exchange rate is getting updated later once
								--To get Correct exchange rate as per FXDealDate and FXValueDate, we need to pass these and call PKGMCCY 
								PKGMCCY.spCalcExchAmt(tFromFundBaseCcy,
								--Kamal@UAT/1343 Changes 07-DEC-20 Ends
																tToFundBaseCcy,
																l_utdtxn04.v_consolidatedtxntbl.SourceID,
																EachRec.settlementamtintxnccy,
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
																tstrErrorProc
																--Kamal@UAT/1343 Changes 07-DEC-20 Starts
																--To get Correct exchange rate as per FXDealDate and FXValueDate, we need to pass these and call PKGMCCY
																,tPseudoSwitchDetailsTbl.FXDealDate
																,tPseudoSwitchDetailsTbl.FXValueDate
																--Kamal@UAT/1343 Changes 07-DEC-20 Ends
																);
								END IF;
								--Pranath@UAT/1238 Changes 14-SEP-20 Ends
								--Harish@UAT/1321 Changes 11-NOV-20 Starts
								Dbg('OFSHK - Post tFromFundBaseCcy: '||tFromFundBaseCcy);					
								Dbg('OFSHK - Post tToFundBaseCcy: '||tToFundBaseCcy);					
								Dbg('OFSHK - Post l_utdtxn04.v_consolidatedtxntbl.SourceID: '||l_utdtxn04.v_consolidatedtxntbl.SourceID);	
								Dbg('OFSHK - Post EachRec.settlementamtintxnccy: '||EachRec.settlementamtintxnccy);
								Dbg('OFSHK - Post l_utdtxn04.v_consolidatedtxntbl.TransactionDate: '||l_utdtxn04.v_consolidatedtxntbl.TransactionDate);
								Dbg('OFSHK - Post l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED: '||l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED);
								Dbg('OFSHK - Post l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED: '||l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED);					
								Dbg('OFSHK - Post l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT: '||l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT);													
								Dbg('OFSHK - Post tstrRateType: '||tstrRateType);	
								Dbg('OFSHK - Post tstrBuySRCSerialNo: '||tstrBuySRCSerialNo);	
								Dbg('OFSHK - Post tstrSellSRCSerialNo: '||tstrSellSRCSerialNo);	
								Dbg('OFSHK - Post tstrDerivedSRCSerialNo: '||tstrDerivedSRCSerialNo);								
								Dbg('OFSHK - Post opErrorCode: '||opErrorCode);	
								Dbg('OFSHK - Post opErrorNumber: '||opErrorNumber);
								Dbg('OFSHK - Post opErrorMsg: '||opErrorMsg);						
								Dbg('OFSHK - Post tstrErrorProc: '||tstrErrorProc);									
								--Harish@UAT/1321 Changes 11-NOV-20 Ends						
							END IF;
							--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
							--Pranath@UAT/1296 Changes 12-OCT-20 Starts
							--IFDS source ID will not have exchangerate maintained in sytem ,it will be taken from GORECON from below code
							--IF opErrorCode <> 'I-SUCCESS'  THEN
							IF opErrorCode <> 'I-SUCCESS' AND  NVL(l_utdtxn04.v_consolidatedtxntbl.SourceID,'~') <> 'IFDS' THEN
							--Pranath@UAT/1296 Changes 12-OCT-20 Ends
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

							IF tstrRateType = 'B' THEN
								l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO := tstrBuySRCSerialNo;
							ELSIF tstrRateType = 'S' THEN
								l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO := tstrSellSRCSerialNo;
							ELSIF tstrRateType = 'D' THEN
								l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO := tstrDerivedSRCSerialNo;
							--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
							ELSE
								Dbg('Inside Else');
							--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends		
							END IF;

							l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden := NULL;

							IF tToCcyRoundTrunc = 'R' THEN
								l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED, tToCcyNoOfDec);
							ELSIF tToCcyRoundTrunc = 'T' THEN
								l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED, tToCcyNoOfDec);
							--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
							ELSE
								Dbg('Inside Else');
							--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends		
							END IF;

							--dbg('The Net Amount is :' ||EachRec.NetAmtInFBCcy);
							dbg('OFSHK Exchange Rate is: '||l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED);
							dbg('OFSHK Amount Applied is: '||l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED);
							dbg('OFSHK Euro Equivlent is: '||l_utdtxn04.v_consolidatedtxntbl.EUROEQUIVALENT);
							dbg('OFSHK Exchange rate serial no: '||l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO);
							--Chandrakanth@UAT/1113 Changes 20-JUL-20 Starts
							pkgCustomUtils_Custom.spCmnCheckClientCtryAMC('BSHKSPECIFIC',tAMCID,pkBSHKSPECIFIC);
							DBG('OFSHK pkBSHKSPECIFIC=: '||pkBSHKSPECIFIC);
							DBG('OFSHK tToFundBaseCcy: '||tToFundBaseCcy);
							DBG('OFSHK tTransactionCurrency: '||tTransactionCurrency);
							DBG('OFSHK Pre l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED: '||l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED);
							DBG('OFSHK Pre l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount: '||l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount);							
							IF NVL(pkBSHKSPECIFIC,0) <> 0 THEN
							--Harish@UAT/1195 Changes 25-AUG-20 Starts		
								--IF tToFundBaseCcy = tTransactionCurrency THEN							
								  IF tToFundBaseCcy = tTransactionCurrency AND l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED IS NOT NULL THEN
							--Harish@UAT/1195 Changes 25-AUG-20 Ends		
									l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount := l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED;
								END IF;
							END IF;
							--Chandrakanth@UAT/1113 Changes 20-JUL-20 Ends							
							--Vazeem@HSBC FCIS6.2 UAT/123 On 01-Jun-2006 End
							--sushree HSBC FCIS6.2 UAT/123 retro on 07/12/2006 End
						END IF;
						--AFS Retro Hari@Blore 28/11/2005(Anil@AFS-UAT5.10/65 on 07-May-2005 Start <<)
					END IF;

					--AFS Retro Hari@Blore 28/11/2005(Anil@AFS-UAT5.10/65 on 07-May-2005 End   <<   )
					--Soujanya,FCIS 6.3, OMIA/IUT 26/05/2006 Start
					--tconsolidatedtxntblrec.OverrideExchangeRate             := EachSUB.OverrideExchangeRate;
					--Soujanya,FCIS 6.3, OMIA/IUT 26/05/2006 End
					--Vazeem@HSBC FCIS6.1 UT#49 On 18-Feb-2006 Start
					--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
					IF tPseudoCmnPriceDt IS NULL THEN
						spCmnCheckClientCtry('PSEUDOCMNPRICE', tPseudoCmnPriceDt, ipModuleId);
					END IF;

					IF NVL(EachRec.OverrideSwitchInPriceDate,'N') = 'N' THEN	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1440/1530/1541/1547 :: Salonee :: 28-Jul-2016
						IF tPseudoCmnPriceDt = 0 THEN
							--tConsolidatedTxnTblRec.FromPriceDate := EachSUB.SubscriptionPriceDate;
							l_utdtxn04.v_consolidatedtxntbl.FromPriceDate := tPseudoSwitchDetailsTbl.SubscriptionPriceDate;
							--Vazeem@HSBC FCIS6.5 UAT/2610 Start
							IF sfFmgIsHoliday(to_char(l_utdtxn04.v_consolidatedtxntbl.FromPriceDate, 'dd/mm/yyyy'),
											  l_utdtxn04.v_consolidatedtxntbl.FundID,
											  'F') THEN
								dbg('FromPriceDate ' || l_utdtxn04.v_consolidatedtxntbl.FromPriceDate || ' turned out to be a Holiday!');
								/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start
								SELECT MAX(RuleEffectiveDate)
								  INTO tRuleEffectiveDate
								  FROM FundDemoGraphicsTbl
								 WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
									  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
									  --AND AuthType = 'A'
								   AND Record_Stat = 'O'
								   AND Once_Auth = 'Y'
									  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
								   AND RuleEffectiveDate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate;
								FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
								SELECT ForwardPricing
								  INTO tForwardPricing
								  FROM SpecificFundPriceDateSetupTbl
								 WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
								   AND RuleEffectiveDate = tRuleEffectiveDate
									  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
									  --AND AuthType = 'A'
									  --AND Record_Stat = 'O'
									  --AND Auth_Stat = 'A'
								   AND TransactionType = l_utdtxn04.v_consolidatedtxntbl.TransactionType
									  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
								   AND ROWNUM = 1;

								IF tForwardPricing <> 0 THEN
									dbg('Forward Pricing ');

									IF tPSInPriceAfterPsOut IS NULL THEN
										spCmnCheckClientCtry('PSINDATEAFTROUT', tPSInPriceAfterPsOut, ipModuleID);
									END IF;
									--Pankaj Disable this paarameter and check for P in PS lag maintenance
									IF tPSInPriceAfterPsOut <> 0 THEN
										dbg('Inside PSIn Price After PsOut here :' || EachRec.FundID || '::' || l_utdtxn04.v_consolidatedtxntbl.FundID);
										--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
										--spGetPseudoSwitchLag(EachRec.FundID ,l_utdtxn04.v_consolidatedtxntbl.FundID,tSwitchLag,tPSLagOption,tCalendarBasis);
										spGetPseudoSwitchLag_h_Custom(EachRec.FundID,
																	l_utdtxn04.v_consolidatedtxntbl.FundID,
																	tSwitchLag,
																	tPSLagOption,
																	tCalendarBasis
																	--Pankaj R5 START
																	,tDateDerivationBasic
																	--Pankaj R5 End
																	);
										--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
										dbg('After spGetPseudoSwitchLag');
										--FCIS_12.4.0.0.0$HSBCHK_R13 :: CDSC :: 10FEB2020 :: POOJA YADAV :: STARTS
										BEGIN
											SELECT NVL(A.CDSCCONVOPTION,'~'),NVL(CONSWITCHLAGFORCONVTRADE,0)
											INTO tCDSCCONVOPTION,tCONSWITCHLAGFORCONVTRADE
											FROM FundCustomInfoTbl_Custom A, FundDemoGraphicsTbl B
											WHERE A.FUNDID = Eachrec.fundid
											AND A.FUNDID = B.FundID
											AND A.RuleEffectiveDate =B.RuleEffectiveDate
											And B.LatestRule<>0
											And B.Once_Auth = 'Y'
											And B.Record_Stat = 'O';
											
											SELECT COUNT(1)
											INTO tPcount
											FROM FUNDDEMOGRAPHICSTBL A, GENERALOPERATINGRULESTBL B
											WHERE A.FUNDID = Eachrec.SubscriptionFundID
											AND  A.FUNDID = B.FUNDID
											AND A.RuleEffectiveDate = B.RuleEffectiveDate
											AND A.LATESTRULE <> 0
											AND A.AUTH_STAT ='A'
											AND B.CDSCFUND = 'N';
										EXCEPTION
											WHEN NO_DATA_FOUND THEN 
												tCDSCCONVOPTION := 0;
											WHEN OTHERS THEN 
												tCDSCCONVOPTION := 0;
										END;
										
										IF tCDSCCONVOPTION <> '~' and tPcount > 0 and tCONSWITCHLAGFORCONVTRADE = 'N' THEN
											tSwitchLag := 0;
											tPSLagOption := 'T';
										END IF;
										Dbg('tSwitchLag--->'||tSwitchLag);
										--FCIS_12.4.0.0.0$HSBCHK_R13 :: CDSC :: 10FEB2020 :: POOJA YADAV :: ENDS
										--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
										/*
										IF tPSLagOption = 'U' AND tSwitchLag > 0 THEN  --User Defined lag
											IF tCalendarBasis = 'S' THEN
												tHolidayentitytype := 'S';
												tHolidayentityid := 'SYSTEM';
											ELSIF tCalendarBasis = 'M' THEN
												tHolidayentitytype := 'M';
												SELECT AMCID INTO tHolidayentityid
												FROM FundDemoGraphicsTbl
												WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
												--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
												--AND  AUTHTYPE = 'A'
												AND Record_Stat = 'O'
												AND Once_Auth = 'Y'
												--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
												AND LatestRule <> 0;
											ELSIF tCalendarBasis = 'F' THEN
												tHolidayentitytype := 'F';
												tHolidayentityid := l_utdtxn04.v_consolidatedtxntbl.FundID;
											END IF;

											spFmgGetNextWorkDate(l_utdtxn04.v_consolidatedtxntbl.FromPriceDate
																, tSwitchLag
																, tPSOutPriceDate
																, opErrorCode
																, opErrorMsg
																, ipModuleID
																, tHolidayentityid
																,tHolidayentitytype
																);
										ELSIF tPSLagOption = 'S' THEN  --Settlement Date
											tPSOutPriceDate := EachRec.SettlementDate;
										ELSE
											tPSOutPriceDate := EachRec.FromPriceDate;
										END IF;
										*/
										--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanmay  :: IUT#262::Starts If block is added
										If tDateDerivationBasic = 'P' And tPSLagOption != 'N' Then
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
											--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1537 :: Salonee :: 27-Jul-2016 :: Start
											--ELSE
											ELSIF tPSLagOption = 'S' THEN
											--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1537 :: Salonee :: 27-Jul-2016 :: End
												tPSLagDate := EachRec.SettlementDate;
											--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
											ELSE
												Dbg('Inside Else');
											--FCIS_12.4.0.-0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends		
											END IF;

											--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1537 :: Salonee :: 27-Jul-2016 :: Start
											IF NVL(tPSLagOption,'N') = 'N' THEN
												tPSOutPriceDate := EachRec.FromPriceDate;
											ELSE
											--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1537 :: Salonee :: 27-Jul-2016 :: End
											dbg('tCalendarBasis:'||tCalendarBasis);--pooja r13
											dbg('tPSLagDate:'||tPSLagDate);
											dbg('tSwitchLag:'||tSwitchLag);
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
													--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
													ELSE
														Dbg('Inside Else');
													--FCIS_12.4.0.-0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends	
													END IF;

													DBG('tPSLagDate ..' || tPSLagDate);
													DBG(' tSwitchLag : ' || tSwitchLag || ' ' || 'tPSLagDate : ' || tPSLagDate || ' ' || 'tHolidayEntityID : ' ||
														tHolidayEntityID || ' ' || ' tHolidayEntityType : ' || tHolidayEntityType || ' ' || ' tCalendarBasis : ' ||
														tCalendarBasis);
													spFmgGetNextWorkDate(tPSLagDate, --ipCurrentDate
																		 tSwitchLag, --ipNumberOfDays
																		 tNextWorkDate, --opNextWorkingDate
																		 opErrorCode, --opErrorCode
																		 opErrorMsg, --opErrorMsg
																		 --FCIS_12.4.0.0.0$HSBCHK_R18 :: Sandhya Mupparaju :: FCIS14.4 Upgrade ::30-Sep-2020 :: Start
                                                                         --ipModuleID, --ipModuleID
                                                                         L_UTDTXN04.V_CONSOLIDATEDTXNTBL.MODULEID,
                                                                         --FCIS_12.4.0.0.0$HSBCHK_R18 :: Sandhya Mupparaju :: FCIS14.4 Upgrade ::30-Sep-2020 :: End
																		 tHolidayEntityID, --ipEntityId
																		 tHolidayEntityType --ipEntityType
																		 );
													IF opErrorCode <> 'I-SUCCESS' THEN
														RAISE BODExcep;
													END IF;

													DBG('tNextWorkDate..' || tNextWorkDate);
													tPSOutPriceDate := tNextWorkDate;
												ELSE
													tPSOutPriceDate := tPSLagDate + tSwitchLag;
												END IF;
												dbg('tPSOutPriceDate check :'||tPSOutPriceDate);
												--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
												--There is a chance that tPSOutPriceDate falls on Holiday since we are taking the frompricedate/settlementdate
												spFMGGetCalendarDetails(tPSOutPriceDate --ipAppDate
																	   ,
																		1 --ipNumberOfDaysPre
																	   ,
																		1 --ipNumberOfDaysNext
																	   ,
																		ipModuleID --ipModuleId
																	   ,
																		tHoliday --opHoliday
																	   ,
																		tPreviousWorkDate --opPrevWorkDate
																	   ,
																		tNextWorkDate --opNextWorkDate
																	   ,
																		opErrorCode --opErrCode
																	   ,
																		opErrorMsg --opErrDescription
																	   ,
																		l_utdtxn04.v_consolidatedtxntbl.FundID --ipEntityId
																	   ,
																		'F' --ipEntityType
																		);

												IF opErrorCode <> 'I-SUCCESS' THEN
													RAISE BODExcep;
												END IF;

												IF tholiday <> 0 THEN
													tPSOutPriceDate := tNextWorkDate;
												END IF;
											END IF; --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1537 :: Salonee :: 27-Jul-2016
										Else
											tPSOutPriceDate := l_utdtxn04.v_consolidatedtxntbl.TransactionDate;
										End If;
									ELSE

										tPSOutPriceDate := l_utdtxn04.v_consolidatedtxntbl.TransactionDate;
									END IF;

									dbg('Getting New priceDate for :' || tPSOutPriceDate);
									dbg('l_utdtxn04.v_consolidatedtxntbl.TransactionDate:'||l_utdtxn04.v_consolidatedtxntbl.TransactionDate);
									spCmnGetPriceDates(tPSOutPriceDate,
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
													   --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
													   --, l_utdtxn04.v_consolidatedtxntbl.RefType
													   --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
													   );

									dbg('tValidPrice ' || tValidPrice);
									dbg('SubPriceDate ' || l_utdtxn04.v_consolidatedtxntbl.FromPriceDate);

									IF pkgError.ErrorCode != 'I-SUCCESS' OR tValidPrice = 'N' THEN
										pkgError.ErrorCode     := 'E-INVFROMPRICEDATE';
										pkgError.Description   := 'Not a valid FROM Price date for the Fund';
										pkgError.ErrorNumber   := 90083;
										pkgError.ProcedureName := 'sfValidatePriceBasis';
										pr_log_error(g_function_id, g_Source, pkgError.ErrorCode, pkgError.Description); --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
										RAISE BODExcep;
									END IF;
								END IF; --IF tForwardPricing <> 0 THEN
							END IF; --IF sfFmgIsHoliday
							--Vazeem@HSBC FCIS6.5 UAT/2610 End
						END IF;
						--Vazeem@HSBC FCIS6.1 UT#49 On 18-Feb-2006 End
					END IF;	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1440/1530/1541/1547 :: Salonee :: 28-Jul-2016
					DBG('l_utdtxn04.v_consolidatedtxntbl.FromPriceDate:'||l_utdtxn04.v_consolidatedtxntbl.FromPriceDate);
					
					--Raman Starts Changes on 21-June-2006 FOR FCIS6.3-ITR2-SCF#8-HSBC-9NT418
					--IF No Settlement Date is given for Subscription Leg THEN Settlement Date is going as NULL so
					--Only IF Subscription Settlement Date IS NOT NULL System will assign the Settlement Date
					IF tPseudoSwitchDetailsTbl.SubscriptionSettlementDate IS NOT NULL THEN
						--tconsolidatedtxntblrec.SettlementDate := EachSUB.SubscriptionSettlementDate;
						l_utdtxn04.v_consolidatedtxntbl.SettlementDate := tPseudoSwitchDetailsTbl.SubscriptionSettlementDate;
					END IF;
					--Raman Ends Changes on 21-June-2006 FOR FCIS6.3-ITR2-SCF#8-HSBC-9NT418
				END IF;
				dbg('check l_utdtxn04.v_consolidatedtxntbl.TransactionDate:'||l_utdtxn04.v_consolidatedtxntbl.TransactionDate);
				dbg('Comming To GO Switch In Common Dealing Date Check --->'||tCommonDealingDate);
				dbg('check l_utdtxn04.v_consolidatedtxntbl.TransactionDate:'||l_utdtxn04.v_consolidatedtxntbl.TransactionDate);
				dbg('Comming To GO Switch In Common Dealing Date Check --->'||tCommonDealingDate);
				--Pranath@UAT/1222 Changes 08-SEP-20 Starts
				--Code Revamped
				tCheckBackDatedSicavTxn := 'N';
				--Pranath@UAT/1222 Changes 08-SEP-20 Ends
				--Manisha : HSBC R6 :IUT#207 : 25-Apr-2018 : Strat 
				IF tCommonDealingDate IS NULL Then
					dbg('tCommonDealingDate is null' );
				--Manisha : HSBC R6 : IUT#360 : 25-5-2018 : Start
				--ELSIF NVL(tCommonDealingDate,'~') = 'N' Then				
				--ELSIF NVL(tCommonDealingDate,'~') = 'N' AND l_utdtxn04.v_consolidatedtxntbl.TRANSACTIONDATE >= PKGGLOBAL.APPDATE Then 
				--Manisha : HSBC R6 : IUT#360 : 25-5-2018 : End
					--dbg('tCommonDealingDate is No' );
					--l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS               := 'I';
					--l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED              := NULL;
					--l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO             := NULL;
					--l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERRIDEN            := NULL;
					--l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO    := NULL;
					--l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate             := 'N';
					--l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED			:= 0; --Manisha : HSBC R6: IUT#357 : 23-5-2018
				--Manisha : HSBC R6 : IUT#360 : 25-5-2018 : Start
				--ELSIF NVL(tCommonDealingDate,'~') = 'Y' THEN
				--Pranath@UAT/1214 Changes 03-SEP-20 Starts
				--When Common Dealing Date is "Y" ,Transaction date of switch In wont be >= App Date 
				--So Removing this condition.
 				--ELSIF NVL(tCommonDealingDate,'~') = 'Y' AND l_utdtxn04.v_consolidatedtxntbl.TRANSACTIONDATE >= PKGGLOBAL.APPDATE THEN
				--Pranath@UAT/1238 Changes 14-SEP-20 Starts
				ELSIF NVL(tCommonDealingDate,'~') IN ('Y','N') THEN 
				--Pranath@UAT/1238 Changes 14-SEP-20 Ends
				--Manisha : HSBC R6 : IUT#360 : 25-5-2018 : End
				--Pranath@UAT/1214 Changes 03-SEP-20 Ends
					dbg('Common Dealing Date is--->'||tCommonDealingDate);
					BEGIN
						Select CASE
									WHEN eachrec.TRANSACTIONCURRENCY = Nvl(A.UnitCurrency, eachrec.TRANSACTIONCURRENCY)	THEN
										EXCHANGERATE
									ELSE
										1/EXCHANGERATE
						END CASE
						INTO l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied
						From GORECONDETAILSTBL_CUSTOM A,
							GOTRADINGDETAILTBL_CUSTOM B
						Where B.TRANSACTIONNUMBER = eachrec.TRANSACTIONNUMBER
						And A.GONumber = B.GONumber
						and Mismatchstatus <> 'GNS';
					EXCEPTION
					WHEN NO_DATA_FOUND THEN
						Dbg('In When Others fof Selecting GO Number ...'||substr(sqlerrm,1,255));
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS               := 'I';
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED              := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO             := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERRIDEN            := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO    := NULL;
						l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate             := 'N';
						l_utdtxn04_Custom.v_constxncustom.Commondealingdate				 := tCommonDealingDate;	
						--Pranath@UAT/1222 Changes 08-SEP-20 Starts
						tCheckBackDatedSicavTxn := 'Y';
						--Pranath@UAT/1222 Changes 08-SEP-20 Ends
					WHEN OTHERS THEN
						Dbg('In When Others fof Selecting GO Number ...'||substr(sqlerrm,1,255));
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS               := 'I';
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED              := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO             := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERRIDEN            := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO    := NULL;
						l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate             := 'N';
						l_utdtxn04_Custom.v_constxncustom.Commondealingdate				 := tCommonDealingDate;	
						--Pranath@UAT/1222 Changes 08-SEP-20 Starts
						tCheckBackDatedSicavTxn := 'Y';
						--Pranath@UAT/1222 Changes 08-SEP-20 Ends
							
						
					END;
					DBG('Exchange rate available in Recon ?? l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied  -->'||l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied );
					--Pranath@UAT/1238 Changes 14-SEP-20 Starts
					--TRANSACTION MODE IS "U"
					--ExchangeRate will be applied on OUT LEG
					--So making "C" when it is available in GORECONDETAILSTBL_CUSTOM
					IF l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied IS NOT NULL  AND  EachRec.TransactionMode = 'U' THEN
						dbg('Comming Here to assign Fx for TransactionMode U--->');
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS               := 'C';
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO             := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERRIDEN            := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO    := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED              := NULL;
						l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate             := 'N';
						l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED 					 := l_utdtxn04.v_consolidatedtxntbl.transactioncurrencyamount;
						l_utdtxn04_Custom.v_constxncustom.Commondealingdate				 := tCommonDealingDate;				
					--TRANSACTION MODE IS "A"
					--ExchangeRate will be applied on IN LEG
					--So making "C" when it is available in GORECONDETAILSTBL_CUSTOM
					ELSIF l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied IS NOT NULL  AND  EachRec.TransactionMode = 'A' AND tCommonDealingDate = 'Y' THEN
						dbg('Comming Here to assign Fx for TransactionMode A--->');
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS               := 'C';
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO             := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERRIDEN            := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO    := NULL;
						l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate             := 'N';
						l_utdtxn04_Custom.v_constxncustom.Commondealingdate				 := tCommonDealingDate;
						l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := l_utdtxn04.v_consolidatedtxntbl.transactioncurrencyamount * l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied;
						IF tToCcyRoundTrunc = 'R' THEN
							l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED, tToCcyNoOfDec);
						ELSIF tToCcyRoundTrunc = 'T' THEN
							l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED, tToCcyNoOfDec);
						--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
						ELSE
							Dbg('Inside Else');
						--FCIS_12.4.0.-0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends	
						END IF;						
						dbg('After Assignment Values are --->');
						dbg('l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS --->'||l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS);
						dbg('l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate --->'||l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate);
						dbg('l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED --->'||l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED);
					ELSIF l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied IS NOT NULL  AND  EachRec.TransactionMode = 'A' AND tCommonDealingDate = 'N' THEN
						dbg('Comming Here to assign Fx for TransactionMode A--->');
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS               := 'I';
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO             := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERRIDEN            := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO    := NULL;
						l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate             := 'N';
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED              := NULL;
						l_utdtxn04_Custom.v_constxncustom.Commondealingdate				 := tCommonDealingDate;						
						--Pranath@UAT/1222 Changes 08-SEP-20 Starts 
						tCheckBackDatedSicavTxn := 'Y';
						--Pranath@UAT/1222 Changes 08-SEP-20 Ends
					ELSE
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS               := 'I';
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED              := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO             := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERRIDEN            := NULL;
						l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO    := NULL;
						l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate             := 'N';
						l_utdtxn04_Custom.v_constxncustom.Commondealingdate				 := tCommonDealingDate;	
						--Pranath@UAT/1222 Changes 08-SEP-20 Starts
						tCheckBackDatedSicavTxn := 'Y';
						--Pranath@UAT/1222 Changes 08-SEP-20 Ends
					END IF;
				ELSE
					dbg('In Else Part of Sicav Switch In' );
				END IF;
				--Pranath@UAT/1222 Changes 08-SEP-20 Starts 
				---BACKDATED SICAV - SICAV SWITCH IN WHICH HAS OVERRIDDEN EXCHANGERATE 
				--COMMONDEALINGDATE IS 'Y','N'
				--NO ENTRY IN GOTRADINGDETAILTBL_CUSTOM
				dbg('Reached Backadated Sicav Sicav Switch In Check-->'||tCheckBackDatedSicavTxn);
				IF NVL(tCommonDealingDate,'~') IN ('Y','N')  AND l_utdtxn04.v_consolidatedtxntbl.SourceID = 'IFDS' AND 
						l_utdtxn04.v_consolidatedtxntbl.TRANSACTIONDATE < PKGGLOBAL.APPDATE AND NVL(tPseudoSwitchDetailsTbl.OverrideExchangeRate,'N') = 'Y' AND tCheckBackDatedSicavTxn = 'Y' THEN
						IF tPseudoSwitchDetailsTbl.ExchangeRateStatus = 'C' THEN
							dbg('OverrideExchangeRate Is YES So assigning-->tPseudoSwitchDetailsTbl values');
							l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS  		  	:= tPseudoSwitchDetailsTbl.ExchangeRateStatus;
							l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED           	:= NVL(tPseudoSwitchDetailsTbl.EXCHANGERATEAPPLIED,tPseudoSwitchDetailsTbl.ExchangeRateOverriden);
							l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO          	:= tPseudoSwitchDetailsTbl.EXCHANGERATESERIALNO;
							l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden         	:= tPseudoSwitchDetailsTbl.ExchangeRateOverriden;
							l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEOVERIDDENSERIALNO 	:= tPseudoSwitchDetailsTbl.EXCHANGERATEOVERRIDDENSERIALNO;
							l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate			:= tPseudoSwitchDetailsTbl.OverrideExchangeRate;
							l_utdtxn04_Custom.v_constxncustom.Commondealingdate				:= tCommonDealingDate;	
						
							DBG('All Assignment Done So Calulating AMOUNTAPPLIED -->');
							IF l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied IS NOT NULL THEN						
								l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := l_utdtxn04.v_consolidatedtxntbl.transactioncurrencyamount * l_utdtxn04.v_consolidatedtxntbl.ExchangeRateApplied;
								IF tToCcyRoundTrunc = 'R' THEN
									l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := ROUND(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED, tToCcyNoOfDec);
								ELSIF tToCcyRoundTrunc = 'T' THEN
									l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED := TRUNC(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED, tToCcyNoOfDec);
								ELSE
									Dbg('Inside Else');	
								END IF;							
							END IF;							
						END IF;
					dbg('End OF Backdated Sicav Sicav Assignment-->');
				END IF;
				DBG('l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED -->'||l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED);
				DBG('l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS -->'||l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS );
				DBG('l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED -->'||l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED);
				DBG('l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO -->'||l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESERIALNO);
				DBG('l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden -->'||l_utdtxn04.v_consolidatedtxntbl.ExchangeRateOverriden);
				DBG('l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate -->'||l_utdtxn04.v_consolidatedtxntbl.OverrideExchangeRate);
				Dbg('exchangge rate status and applied exch rate ' ||l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS||'-'||l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED);
				--Manisha : HSBC R6 :IUT#207 : 25-Apr-2018 : End 
				CLOSE c_Pseudosub;--c_PseudoSwitch
				--Raja End Retro FOR HSBC-SGP Migration on  04-Sep-2008 <<

				--Raman Ends Changes on 21-June-2006 FOR FCIS6.3-ITR2-SCF#8-HSBC-9NT418
				--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
				--Sushree@HSBC FCIS6.5 UAT/1844 start
				IF NOT tBlnIsMergerTxn THEN /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018*/
					BEGIN
						--Sushree@HSBC FCIS6.5 UAT/1844 end
                    --FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
				    --Select NVL(Otherinfo8,'N')
					SELECT NVL(DefaultPaymentDetlSwitchOutFnd,'N')
					  INTO tDefaultSettlmentDet
					  --FROM FundAddinfotbl
					  FROM FundCustomInfoTbl_Custom
					--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: End
						 WHERE FundID = EachRec.SubscriptionFundID
							  --AND AuthType = 'A'    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
							  --Vipul@HSBC FCIS 6.5 on 09-09-2009 PROD\2125 Start
							  /*
															  AND RuleeffectiveDate = (SELECT RuleeffectiveDate
																		  FROM FundDemoGraphicsTbl
																		  WHERE FundID = EachRec.SubscriptionFundID
																		  AND LatestRule<>0
																		  AND AUTHTYPE = 'A');
															  */
						   /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start
						   AND RuleeffectiveDate = (SELECT MAX(RuleEffectiveDate)
													  FROM FundDemoGraphicsTbl
													 WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
													   AND RuleEffectiveDate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate
														  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
													   AND Record_Stat = 'O'
													   AND Once_Auth = 'Y');
							*/
							AND RuleEffectiveDate = tRuleEffectiveDate;
							/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
						--Vipul@HSBC FCIS 6.5 on 09-09-2009 PROD\2125 End
						--Sushree@HSBC FCIS6.5 UAT/1844 start
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							tDefaultSettlmentDet := 'N';
						WHEN TOO_MANY_ROWS THEN
							tDefaultSettlmentDet := 'N';
						WHEN OTHERS THEN
							tDefaultSettlmentDet := 'N';
					END;
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
				ELSE
					tDefaultSettlmentDet := 'Y';
				END IF;
				Dbg('tParkMoneyApp ->'||tParkMoneyApp);
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
				--Sushree@HSBC FCIS6.5 UAT/1844 end
				--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008

				--Vijay HSBC Pseudo switch in Restricting DEFAULT DueDate on 11-06-2010 Statrs
				spCmnCheckClientCtry('AMHKSPECNODEFT', tAMHKSPECNODEFT, ipmoduleid);
				--Vijay HSBC Pseudo switch in Restricting DEFAULT DueDate on 11-06-2010 Ends
				--AFS Retro Hari@Blore 28/11/2005(Anil@AFS-UAT5.10/57 on 28-Apr-2005 Start >>)
				--Vazeem@HSBC FCIS6.3 UAT/250 Start
				--Need to Fill Dealing Date aslo.
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start
				SELECT MAX(RuleEffectiveDate)
				  INTO truleeffectivedate
				  FROM FundDemoGraphicsTbl
				 WHERE FundID = l_utdtxn04.v_consolidatedtxntbl.FundID
				   AND RuleEffectiveDate <= l_utdtxn04.v_consolidatedtxntbl.TransactionDate;
				*/
				IF tBlnIsMergerTxn THEN
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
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
										l_utdtxn04.v_consolidatedtxntbl.DealingDate);
					IF l_utdtxn04.v_consolidatedtxntbl.DealingDate IS NULL THEN
						l_utdtxn04.v_consolidatedtxntbl.DealingDate := l_utdtxn04.v_consolidatedtxntbl.FromPriceDate;
					END IF;
				END IF;	/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018*/
				dbg('Dealing Date is :' || l_utdtxn04.v_consolidatedtxntbl.DealingDate);
				--Vazeem@HSBC FCIS6.3 UAT/250 End
				--Vazeem@HSBC FCIS6.3 UAT/328 Start
				--Vazeem@HSBC FCIS6.5 UAT/2027 Start Commented (settlement date is derived below)
				/*
                --sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
                IF tDefaultSettlmentDet = 'N' THEN
                    --sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
                    spCmnGetSettlementDate(
                                         tconsolidatedtxntblrec.UnitHolderID                    --ipUnitholderID
                                        ,tconsolidatedtxntblrec.FundID                          --ipFundID
                                        ,tconsolidatedtxntblrec.TransactionType                 --ipTransactionType
                                        ,tconsolidatedtxntblrec.DealingDate                      --ipTransactionDate
                                        ,tconsolidatedtxntblrec.TransactionCurrency             --ipTransactionCurrency
                                        ,NVL(tAgentCode,tconsolidatedtxntblrec.AgentCode)
                                        ,NULL                                                   --ipUHAccountType
                                        ,tconsolidatedtxntblrec.ModuleID                        --ipModuleID
                                        ,opErrorCode                                            --opErrorCode
                                        ,opErrorNumber                                          --opErrorNumber
                                        ,opErrorMsg                                             --opErrorMessage
                                        ,tconsolidatedtxntblrec.SettlementDate                  --opSettlementDate
                                        );
                    --sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
                END IF;
                --sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
                IF opErrorCode <> 'I-SUCCESS' THEN
                    RAISE BODExcep;
                END IF;
                */
				--Vazeem@HSBC FCIS6.5 UAT/2027 Start
				BEGIN
					SELECT AllKycReceived
					  INTO l_utdtxn04.v_consolidatedtxntbl.KYCReceived
					  FROM UnitholderDetailTbl a
					 WHERE UnitHolderID = l_utdtxn04.v_consolidatedtxntbl.UnitHolderID
						  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
						  --AND  AuthRejectStatus = 'A'
					   AND EXISTS (SELECT 1
							  FROM UnitHolderTbl b
							 WHERE b.UnitHolderID = a.UnitHolderID
							   AND b.Record_Stat = 'O'
							   AND b.Once_Auth = 'Y')
						  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
					   AND ROWNUM = 1;
				EXCEPTION
				    WHEN NO_DATA_FOUND THEN
			        l_utdtxn04.v_consolidatedtxntbl.KYCReceived := 0;
					WHEN OTHERS THEN
						l_utdtxn04.v_consolidatedtxntbl.KYCReceived := 0;
				END;
				--Vazeem@HSBC FCIS6.3 UAT/328 End
				dbg('Before setting Load Override details');
				FOR EachLoadOverrideRec IN c_PseudoLoadOverrideInfo(EachRec.SubscriptionFundID, EachRec.TransactionNumber)
				LOOP
					DBG('EachLoadOverrideRec.projectedreturnvalue :'||EachLoadOverrideRec.Projectedreturnvalue);
					spSetLoadOverRideData(EachLoadOverrideRec.LoadId,
										  EachLoadOverrideRec.FundID,
										  EachLoadOverrideRec.ChangeType,
										  EachLoadOverrideRec.ChangeValue,
										  EachLoadOverrideRec.GroupId,
										  --Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
										  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
										  --,EachLoadOverrideRec.TOBID
										  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
										  --Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
										  --FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT#764 :: Ramanjuneyalu :: 20-Feb-2017 :: Start
										  EachLoadOverrideRec.Campaigncode,
										  EachLoadOverrideRec.Campaignloadid,
										  EachLoadOverrideRec.Projectedreturnvalue
										  --FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT#764 :: Ramanjuneyalu :: 20-Feb-2017 :: End
										  );
				END LOOP;

				dbg('Load Override details Count:' || l_utdtxn04.v_overridereturnvaluestbl.COUNT);
				dbg('Before setting Derived Load Override details');
				--salonee check this  - table does not have this field in PseudoSwitchDetailsTbl_DerLovd --therefore commenting
				FOR EachDerLoadOverrideRec IN c_PseudoLoadDerOverrideInfo(EachRec.SubscriptionFundID, EachRec.TransactionNumber)
				LOOP
					spSetDeriveLoadOverrideData(EachDerLoadOverrideRec.DerivedLoadID,
												EachDerLoadOverrideRec.FundID,
												EachDerLoadOverrideRec.ParentLoadId,
												--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
												/*
												EachDerLoadOverrideRec.ChangeType,
												EachDerLoadOverrideRec.ChangeValue
												*/
												EachDerLoadOverrideRec.DerChangeType,
												EachDerLoadOverrideRec.DerChangeValue
												--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
												);
				END LOOP;
				dbg('Derived Load Override details Count:' || l_utdtxn04.v_derivedoverrideretvaltbl.COUNT);
				--AFS Retro Hari@Blore 28/11/2005(Anil@AFS-UAT5.10/57 on 28-Apr-2005 End   <<)
				SPfILLlOADoVERRIDEdETAILS(EachRec.UnitHolderID, EachRec.SubscriptionFundID, EachRec.CIFNumber, EachRec.TransactionDate);
				spFillDerivedLODetails(EachRec.UnitHolderID, EachRec.SubscriptionFundID, EachRec.CIFNumber, EachRec.TransactionDate);
				--Shirish   18/12/2004 FCIS5.10 AFS Specific Pseudo Switch Details related changes End

				--Raman Starts Changes on 16-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
				--FCIS6.3 HSBC Recording Bank Details Sushree on 10/05/2006
				dbg('Before calling pkgSettlementProcess.sfInitializePlsqlStructures');
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				/*
                IF Not pkgSettlementProcess.sfInitializePlsqlStructures(l_utdtxn04.v_txnsettlementtbl) THEN
                    dbg('The Function sfInitializePlsqlStructures Failed...');
                END IF;
                */
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				dbg('After calling pkgSettlementProcess.sfInitializePlsqlStructures');
				--Sushree End
				--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
				IF tDefaultSettlmentDet = 'Y' THEN
					SELECT PaidDate, SettlementDueDate, PaymentDate, AutoSettlement
					  INTO tPaidDate, tSettlementDueDate, tPaymentDate, tAutoSettlement
					  FROM TxnSettlementTbl a
					 WHERE TransactionNumber = EachRec.TransactionNumber
						  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
						  --AND authrejectstatus='A'
					   AND Record_Stat = 'O'
					   AND Once_Auth = 'Y'
						  --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
					   AND SysReferenceNumber = (SELECT MIN(SysReferenceNumber)
												   FROM TxnSettlementTbl b
												  WHERE a.TransactionNumber = b.TransactionNumber
													   --Jose@HSBC FCIS6.5 UAT/2439 starts
													AND SettlementStatus <> 'R'
													   --Jose@HSBC FCIS6.5 UAT/2439 ends
													   --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
													   --AND AuthRejectStatus='A'
													AND Record_Stat = 'O'
													AND Once_Auth = 'Y'
												 --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
												 );

					l_utdtxn04.v_consolidatedtxntbl.SettlementDate := tSettlementDueDate;

					--This variable is being filled because for NORMAL cases the PaidDate will be NULL
					--pkgAuthorise.pkgCalledFrom  := 'DEFAULTDETAIL'; --salonee check this
				END IF;

				--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
				--tCount              := l_utdtxn04.v_txnsettlementtbl.TransactionNumber.Count;
				tCount := l_utdtxn04.v_txnsettlementtbl.COUNT;
				dbg('tCount = ' || tCount);
				l_utdtxn04.v_txnsettlementtbl(tCount).TransactionNumber 			:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ProductID 					:= l_utdtxn04.v_consolidatedtxntbl.ProductID;
				l_utdtxn04.v_txnsettlementtbl(tCount).PolicyNumber 					:= l_utdtxn04.v_consolidatedtxntbl.PolicyNumber;
				l_utdtxn04.v_txnsettlementtbl(tCount).Sysreferencenumber 			:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).UnitHolderID 					:= l_utdtxn04.v_consolidatedtxntbl.UnitHolderID;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--l_utdtxn04.v_txnsettlementtbl(tCount).AuthRejectStatus         	:= 'A';
				l_utdtxn04.v_txnsettlementtbl(tCount).Auth_Stat 					:= 'A';
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				l_utdtxn04.v_txnsettlementtbl(tCount).paymentreferencenumber 		:= 'PY' || l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
				--Raman Starts Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
				--tTxnSettlementTbl.PaymentMode(tCount)                          	:= 'C' ;
				--tTxnSettlementTbl.SubPaymentMode(tCount)                 			:= 'C' ;
				l_utdtxn04.v_txnsettlementtbl(tCount).PaymentMode 					:= l_utdtxn04.v_consolidatedtxntbl.PaymentMode;
				l_utdtxn04.v_txnsettlementtbl(tCount).SubPaymentMode 				:= l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode;
				--Raman Ends Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
				l_utdtxn04.v_txnsettlementtbl(tCount).paymentcurrency 				:= tFromFundBaseCcy;
				--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
				IF tDefaultSettlmentDet = 'Y' THEN
					l_utdtxn04.v_txnsettlementtbl(tCount).paymentdate 					:= tPaymentDate;
				ELSE
					--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
					l_utdtxn04.v_txnsettlementtbl(tCount).paymentdate 					:= l_utdtxn04.v_consolidatedtxntbl.TransactionDate;
					--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
				END IF;
				--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
				--Vazeem@HSBC FCIS6.5 UAT/1245 Start
				--tTxnSettlementTbl.paymentamount(tCount)                     		:= NVL(l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED,0);
				l_utdtxn04.v_txnsettlementtbl(tCount).paymentamount 				:= NVL(l_utdtxn04.v_consolidatedtxntbl.TransactionCurrencyAmount, 0);
				--Vazeem@HSBC FCIS6.5 UAT/1245 End
				l_utdtxn04.v_txnsettlementtbl(tCount).bankcharges 					:= 0;
				l_utdtxn04.v_txnsettlementtbl(tCount).paymentcharges 				:= 0;
				l_utdtxn04.v_txnsettlementtbl(tCount).exchangeratesource 			:= l_utdtxn04.v_consolidatedtxntbl.SourceID;
				l_utdtxn04.v_txnsettlementtbl(tCount).exchangerate 					:= l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED;
				l_utdtxn04.v_txnsettlementtbl(tCount).paymentfbctxnamount 			:= l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED;
				l_utdtxn04.v_txnsettlementtbl(tCount).settlementduedate 			:= NULL;
				--Narmada@HSBC FCIS 6.3 Production/480 on 13-Jun-2007 Start
				-- While generating subscrption leg by DEFAULT autosettlemet is going as true
				--tTxnSettlementTbl.autosettlement(tCount)                  		:= 1;
				--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
				IF tDefaultSettlmentDet = 'Y' THEN
					l_utdtxn04.v_txnsettlementtbl(tCount).autosettlement 				:= tautosettlement;
				ELSE
					--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
					l_utdtxn04.v_txnsettlementtbl(tCount).autosettlement 				:= 0;
					--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
				END IF;
				--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
				--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23:: UKTA-12267 :: Manish Agrawal :: 11-Sep-2019 :: Starts
				if tUKTxnStatus <> 0 Then
					l_utdtxn04.v_txnsettlementtbl(tCount).autosettlement 				:= 1;
				END IF;
				--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint23:: UKTA-12267 :: Manish Agrawal :: 11-Sep-2019 :: Ends	
				--Narmada@HSBC FCIS 6.3 Production/480 on 13-Jun-2007  End
				l_utdtxn04.v_txnsettlementtbl(tCount).PaymentStatus 				:= l_utdtxn04.v_consolidatedtxntbl.PaymentStatus;
				l_utdtxn04.v_txnsettlementtbl(tCount).settlementmethod				:= 'GA';
				IF l_utdtxn04.v_txnsettlementtbl(tCount).SubPaymentMode IN ('C', 'F') THEN
					l_utdtxn04.v_txnsettlementtbl(tCount).settlementstatus 				:= 'S';
					--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
					IF tDefaultSettlmentDet = 'N' THEN
						--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
						l_utdtxn04.v_txnsettlementtbl(tCount).paiddate 					:= l_utdtxn04.v_consolidatedtxntbl.TransactionDate;
						--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
					ELSE
						l_utdtxn04.v_txnsettlementtbl(tCount).paiddate 					:= tPaidDate;
					END IF;
					--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
				ELSE
					l_utdtxn04.v_txnsettlementtbl(tCount).settlementstatus 				:= 'N';
					--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
					IF tDefaultSettlmentDet = 'N' THEN
						--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
						l_utdtxn04.v_txnsettlementtbl(tCount).paiddate 					:= NULL;
						--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
					ELSE
						l_utdtxn04.v_txnsettlementtbl(tCount).paiddate 					:= tPaidDate;
					END IF;
					--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
				END IF;
				dbg('Calling pkgSettlementProcess.spGetSettlementDueDate');
				--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
				IF tDefaultSettlmentDet = 'N' THEN
					--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
					--Salonee IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Settlement Due Date calculation Start
					pkgSettlementProcess.pkgTxnInformation.CommunicationMode := l_utdtxn04.v_consolidatedtxntbl.CommunicationMode;
					--Salonee IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Settlement Due Date calculation End

					--Pankaj R5 START
					--As per the latest txn FS, settlement date for PS should be derived based on lag maintained.

					If tPseudoSwitchDetailsTbl.SubscriptionSettlementDate Is Not Null Then
						l_utdtxn04.v_consolidatedtxntbl.SettlementDate := tPseudoSwitchDetailsTbl.SubscriptionSettlementDate;
						l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate := tPseudoSwitchDetailsTbl.SubscriptionSettlementDate;
						--tSettlementDueDate := tPseudoSwitchDetailsTbl.SubscriptionSettlementDate;
					Else
						pkgSettlementProcess.spGetSettlementDueDate(l_utdtxn04.v_txnsettlementtbl(tCount).SubPaymentMode,
																	l_utdtxn04.v_consolidatedtxntbl.TransactionType,
																	l_utdtxn04.v_txnsettlementtbl(tCount).PaymentDate,
																	l_utdtxn04.v_consolidatedtxntbl.FundID,
																	l_utdtxn04.v_consolidatedtxntbl.UnitHolderID,
																	--Vazeem@HSBC FCIS6.5 UAT/2027 Start
																	--tconsolidatedtxntblrec.TransactionDate,
																	l_utdtxn04.v_consolidatedtxntbl.DealingDate,
																	--Vazeem@HSBC FCIS6.5 UAT/2027 End
																	l_utdtxn04.v_txnsettlementtbl(tCount).PaymentCurrency,
																	l_utdtxn04.v_consolidatedtxntbl.ModuleID,
																	--Vazeem@HSBC FCIS6.5 UAT/2027 Start
																	--tConsolidatedTxnTblRec.AgentCode,
																	NVL(tAgentCode, l_utdtxn04.v_consolidatedtxntbl.AgentCode),
																	--Vazeem@HSBC FCIS6.5 UAT/2027 End
																	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
																	--l_utdtxn04.v_consolidatedtxntbl.Makerid,
																	l_utdtxn04.v_consolidatedtxntbl.Maker_ID,
																	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
																	ipAppDate,
																	l_utdtxn04.v_consolidatedtxntbl.BranchCode,
																	opErrorCode,
																	opErrorMsg,
																	opErrorNumber,
																	tstrErrorProc,
																	l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate,
																	l_utdtxn04.v_consolidatedtxntbl.RefType --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
																	);

							--Pankaj R5 Start
							/*
							spGetPseudoSwitchLag_h_Custom(EachRec.FundID,
											EachRec.SubscriptionFundID,
											tSwitchLag,
											tPSLagOption,
											tCalendarBasis,
											tDateDerivationBasic
											);

							dbg('After spGetPseudoSwitchLag');

							IF tPSLagOption = 'T' THEN
								tSettlementDate := EachRec.TransactionDate;
							ELSIF tPSLagOption = 'P' THEN
								tSettlementDate := EachRec.FromPriceDate;
								IF tSettlementDate IS NULL THEN
									DBG('Dealing date is null.');
									FOR EachCur IN cur_Allocation(EachRec.TransactionNumber)
									LOOP
										tSettlementDate := EachCur.PriceDate;
									END LOOP;
								END IF;
							ELSIF tPSLagOption = 'D' THEN
								tSettlementDate := EachRec.DealingDate;
							ELSIF tPSLagOption = 'S' THEN
								tSettlementDate := EachRec.SettlementDate;
							END IF;

							IF NVL(tPSLagOption,'N') = 'N' THEN
								tSettlementDate := EachRec.TransactionDate;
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
										 WHERE FundID = EachRec.FundID
										   AND LatestRule <> 0;
										DBG('tHolidayEntityID..' || tHolidayEntityID);
									ELSIF tCalendarBasis = 'F' THEN
										tHolidayEntityType := 'F';
										tHolidayEntityID   := EachRec.FundID;
									END IF;


									DBG('tSettlementDate ..' || tSettlementDate);
									DBG(' tSwitchLag : ' || tSwitchLag || ' ' || '::tSettlementDate : ' || tSettlementDate || ' ' || '::tHolidayEntityID : ' ||
										tHolidayEntityID || ' ' || '::tHolidayEntityType : ' || tHolidayEntityType || ' ' || ':: tCalendarBasis : ' ||
										tCalendarBasis);
									spFmgGetNextWorkDate(tSettlementDate, --ipCurrentDate
														 tSwitchLag, --ipNumberOfDays
														 tNextWorkDate, --opNextWorkingDate
														 opErrorCode, --opErrorCode
														 opErrorMsg, --opErrorMsg
														 ipModuleID, --ipModuleID
														 tHolidayEntityID, --ipEntityId
														 tHolidayEntityType --ipEntityType
														 );
									IF opErrorCode <> 'I-SUCCESS' THEN
										RAISE BODExcep;
									END IF;

									DBG('tNextWorkDate..' || tNextWorkDate);
									tSettlementDate := tNextWorkDate;

								ELSE
									tSettlementDate := tSettlementDate + tSwitchLag;
								End If;


								--There is a chance that tTransactionDate falls on Holiday
								spFMGGetCalendarDetails(tSettlementDate --ipAppDate
													   ,
														1 --ipNumberOfDaysPre
													   ,
														1 --ipNumberOfDaysNext
													   ,
														ipModuleID --ipModuleId
													   ,
														tHoliday --opHoliday
													   ,
														tPreviousWorkDate --opPrevWorkDate
													   ,
														tNextWorkDate --opNextWorkDate
													   ,
														opErrorCode --opErrCode
													   ,
														opErrorMsg --opErrDescription
													   ,
														EachRec.SubscriptionFundID --ipEntityId
													   ,
														'F' --ipEntityType
														);

								IF opErrorCode <> 'I-SUCCESS' THEN
									RAISE BODExcep;
								END IF;

								IF tholiday <> 0 THEN
									tSettlementDate := tNextWorkDate;
								END IF;

							End If;

							--Pankaj R5 End
							*/
						--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details start on 19-11-2008
					End If;
				-- ELSE
				ELSIF NOT tBlnIsMergerTxn THEN /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018*/
					--Vijay HSBC Pseudo switch in Restricting DEFAULT DueDate on 11-06-2010 Statrs
					--tTxnSettlementTbl.SettlementDueDate(tCount) := tSettlementDueDate;
					IF tAMHKSPECNODEFT <> 0 THEN
						--Salonee IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Settlement Due Date calculation Start
						pkgSettlementProcess.pkgTxnInformation.CommunicationMode := l_utdtxn04.v_consolidatedtxntbl.CommunicationMode;
						--Salonee IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Settlement Due Date calculation End
						pkgSettlementProcess.spGetSettlementDueDate(l_utdtxn04.v_txnsettlementtbl(tCount).SubPaymentMode,
																	l_utdtxn04.v_consolidatedtxntbl.TransactionType,
																	l_utdtxn04.v_txnsettlementtbl(tCount).PaymentDate,
																	l_utdtxn04.v_consolidatedtxntbl.FundID,
																	l_utdtxn04.v_consolidatedtxntbl.UnitHolderID,
																	l_utdtxn04.v_consolidatedtxntbl.DealingDate,
																	l_utdtxn04.v_txnsettlementtbl(tCount).PaymentCurrency,
																	l_utdtxn04.v_consolidatedtxntbl.ModuleID,
																	NVL(tAgentCode, l_utdtxn04.v_consolidatedtxntbl.AgentCode),
																	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
																	--l_utdtxn04.v_consolidatedtxntbl.Makerid,
																	l_utdtxn04.v_consolidatedtxntbl.Maker_ID,
																	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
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
					--Vijay HSBC Pseudo switch in Restricting DEFAULT DueDate on 11-06-2010 Ends
				END IF;
				--Sufia IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Requirement Start
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--commenting as SubSettlementDueDate not present in PseudoSwitchDetailsTbl, same needs to be added, confirm with Jo once <TODO>
				/*
                IF tPseudoSwitchDetailsTbl.SubSettlementDueDate IS NOT NULL AND l_utdtxn04.v_consolidatedtxntbl.CommunicationMode ='NS' THEN
                  l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate:= tPseudoSwitchDetailsTbl.SubSettlementDueDate;
                END IF;
                */
				IF tPseudoSwitchDetailsTbl.SubscriptionSettlementDate IS NOT NULL AND l_utdtxn04.v_consolidatedtxntbl.CommunicationMode = 'NS' THEN
					l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate := tPseudoSwitchDetailsTbl.SubscriptionSettlementDate;
				END IF;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				--Sufia IFS-ORA437 FCIS 6.5.0.15.0HSBCHK CR-2603 NSCC BRD Requirement End

				--Vazeem@HSBC FCIS6.5 UAT/2027 Start
				l_utdtxn04.v_consolidatedtxntbl.SettlementDate := l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate;
				--Vazeem@HSBC FCIS6.5 UAT/2027 End

				--sushree HSBC CR-2300 defaulting Pseudo switch out settlement Details end on 19-11-2008
				dbg('tErrorCode   = ' || opErrorCode);
				dbg('tErrorMsg    = ' || opErrorMsg);

				dbg('l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate = ' || l_utdtxn04.v_txnsettlementtbl(tCount).SettlementDueDate);

				l_utdtxn04.v_txnsettlementtbl(tCount).settlementat 						:= 'FBC';
				l_utdtxn04.v_txnsettlementtbl(tCount).ChequeDate 						:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ChequeNumber 						:= NULL;
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: Start*/
				IF l_utdtxn04.v_ConsolidatedTxnTbl.PaymentMode = 'Q' THEN
					l_utdtxn04.v_txnsettlementtbl(tCount).chequecurrency	:= tFromFundBaseCcy;
				END IF;
				/*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018 :: End*/
				--Raman Starts Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
				--tTxnSettlementTbl.chequeamount(tCount)                      			:= EachRec.NetAmtInFBCcy;
				--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
				Isdebug.Writeline('SAL IF Price Ccy available in pkgGenPseudoSwitch: tPriceCurrencyParam: ' || tPriceCurrencyParam ||
								  ' AND l_utdtxn04.v_consolidatedtxntbl.PriceCurrency: ' || l_utdtxn04.v_consolidatedtxntbl.PriceCurrency);
				IF l_utdtxn04.v_ConsolidatedTxnTbl.PaymentMode = 'Q' THEN /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018*/
					IF tPriceCurrencyParam <> 0 AND l_utdtxn04.v_consolidatedtxntbl.PriceCurrency IS NOT NULL THEN
						l_utdtxn04.v_txnsettlementtbl(tCount).chequeamount 						:= EachRec.SettlementAmtInPRCcy;
					ELSE
						--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
						l_utdtxn04.v_txnsettlementtbl(tCount).chequeamount 						:= EachRec.SettlementAmtInFBCcy;
						--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
					END IF;
				END IF; /*FCIS_12.4.0.0.0$HSBCHK_R6 :: Sathiss :: Dev - Fund Merger Changes :: 21-Mar-2018*/
				--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
				--Raman Ends Changes on 19-June-2006 FOR FCIS6.3-ITR1-SCF#373
				l_utdtxn04.v_txnsettlementtbl(tCount).DraweeBankCode 					:= tDraweeBankCode;
				l_utdtxn04.v_txnsettlementtbl(tCount).DraweeBranchName 					:= tTransferBranchCode;
				l_utdtxn04.v_txnsettlementtbl(tCount).PaymentRemarks 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).PaymentType 						:= tPaymentType;
				l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyAddress 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyAddressLine1 			:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyAddressLine2 			:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyAddressLine3 			:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyAddressLine4 			:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyBICCode 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyCountryCode 			:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyPaymentReference 		:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).thirdpartystate 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyUSState 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).ThirdPartyZipCode 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).TransferAccountCurrency 			:= tTransferAccountCurrency;
				l_utdtxn04.v_txnsettlementtbl(tCount).TransferAccountHolderName 		:= tTransferAccountHolderName;
				l_utdtxn04.v_txnsettlementtbl(tCount).TransferAccountNumber 			:= tTransferAccountNumber;
				l_utdtxn04.v_txnsettlementtbl(tCount).TransferAccountType 				:= tTransferAccountType;
				l_utdtxn04.v_txnsettlementtbl(tCount).TransferBranchCode 				:= tTransferBranchCode;
				l_utdtxn04.v_txnsettlementtbl(tCount).transferreferencenumber 			:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).creditcardrefno 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).inkindpaymentdetails 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).paymentaddressdetails 			:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).oldpaymentreferenceno 			:= NULL;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				/*
                l_utdtxn04.v_txnsettlementtbl(tCount).makerid                           := 'SYSTEM';
                l_utdtxn04.v_txnsettlementtbl(tCount).makerdate                         := ipAppDate;
                l_utdtxn04.v_txnsettlementtbl(tCount).countupdateserialno               := 0;
                */
				l_utdtxn04.v_txnsettlementtbl(tCount).Maker_ID 							:= 'SYSTEM';
				l_utdtxn04.v_txnsettlementtbl(tCount).Maker_Dt_Stamp 					:= ipAppDate;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1558 :: Jaspreet :: 8-August-2016 :: Start
				--l_utdtxn04.v_txnsettlementtbl(tCount).Mod_No 							:= 0;
				l_utdtxn04.v_txnsettlementtbl(tCount).Mod_No 							:= 1;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1558 :: Jaspreet :: 8-August-2016 :: End

				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				l_utdtxn04.v_txnsettlementtbl(tCount).lastmodifieduser 					:= 'SYSTEM';
				l_utdtxn04.v_txnsettlementtbl(tCount).lastmodifieddate 					:= ipAppDate;
				dbg('---------------Settlement Information Collected Successfully---------------');
				--dbg('l_utdtxn04.v_txnsettlementtbl.TransactionNumber.Count ='||l_utdtxn04.v_txnsettlementtbl.TransactionNumber.Count);
				dbg('l_utdtxn04.v_txnsettlementtbl.TransactionNumber.Count =' || l_utdtxn04.v_txnsettlementtbl(tCount).TransactionNumber);
				l_utdtxn04.v_txnsettlementtbl(tCount).PAID 								:= 0;
				l_utdtxn04.v_txnsettlementtbl(tCount).EntityID 							:= l_utdtxn04.v_consolidatedtxntbl.EntityID;
				l_utdtxn04.v_txnsettlementtbl(tCount).UHBICCODE							:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).EntityType 						:= l_utdtxn04.v_consolidatedtxntbl.EntityType;
				l_utdtxn04.v_txnsettlementtbl(tCount).paymentAlternateamount 			:= 0;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--l_utdtxn04.v_txnsettlementtbl(tCount).status                          := l_utdtxn04.v_txnsettlementtbl(tCount).settlementstatus;
				--l_utdtxn04.v_txnsettlementtbl(tCount).status is some status defined as Varchar2(5)     in pkgSettlementProcess for TxnSettlement_Rec/Status_Type
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				l_utdtxn04.v_txnsettlementtbl(tCount).Clearingstatus 					:= NULL;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--l_utdtxn04.v_txnsettlementtbl(tCount).PaymentDetailsClicked           := 1;
				--l_utdtxn04.v_txnsettlementtbl(tCount).PaymentDetailsClicked is some PaymentDetailsClicked defined as Number(1)     in pkgSettlementProcess for TxnSettlement_Rec/PaymentDetailsClicked
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				--Raman Ends Changes on 16-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
				--FCIS6.3 HSBC Recording Bank Details Sushree on 10/05/2006
				l_utdtxn04.v_txnsettlementtbl(tCount).SWIFTFORMAT 						:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).BANKCHARGED 						:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARY 						:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD1 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD2 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD3 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYBICCODE 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYACCTNO 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYCODE 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYINFO					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARY 						:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD1 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD2 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD3 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYBICCODE 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYACCTNO 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYCODE 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYINFO 					:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).FURTHERCREDITNAME 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).FURTHERCREDITACCTNO 				:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).REFERENCE1 						:= NULL;
				l_utdtxn04.v_txnsettlementtbl(tCount).REFERENCE2 						:= NULL;
				IF l_utdtxn04.v_consolidatedtxntbl.PaymentMode = 'T' THEN
					l_utdtxn04.v_txnsettlementtbl(tCount).SWIFTFORMAT 						:= tUHBankDetailsRec.SWIFTFORMAT;
					l_utdtxn04.v_txnsettlementtbl(tCount).BANKCHARGED 						:= tUHBankDetailsRec.BANKCHARGED;
					l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARY 						:= tUHBankDetailsRec.BENEFICIARY;
					l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD1 					:= tUHBankDetailsRec.BENEFICIARYADD1;
					l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD2 					:= tUHBankDetailsRec.BENEFICIARYADD2;
					l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYADD3 					:= tUHBankDetailsRec.BENEFICIARYADD3;
					l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYBICCODE 				:= tUHBankDetailsRec.BENEFICIARYBICCODE;
					l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYACCTNO 				:= tUHBankDetailsRec.BENEFICIARYACCTNO;
					l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYCODE 					:= tUHBankDetailsRec.BENEFICIARYCODE;
					l_utdtxn04.v_txnsettlementtbl(tCount).BENEFICIARYINFO 					:= tUHBankDetailsRec.BENEFICIARYINFO;
					l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARY 						:= tUHBankDetailsRec.INTERMEDIARY;
					l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD1 					:= tUHBankDetailsRec.INTERMEDIARYADD1;
					l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD2 					:= tUHBankDetailsRec.INTERMEDIARYADD2;
					l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYADD3 					:= tUHBankDetailsRec.INTERMEDIARYADD3;
					l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYBICCODE 				:= tUHBankDetailsRec.INTERMEDIARYBICCODE;
					l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYACCTNO 				:= tUHBankDetailsRec.INTERMEDIARYACCTNO;
					l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYCODE 					:= tUHBankDetailsRec.INTERMEDIARYCODE;
					l_utdtxn04.v_txnsettlementtbl(tCount).INTERMEDIARYINFO 					:= tUHBankDetailsRec.INTERMEDIARYINFO;
					l_utdtxn04.v_txnsettlementtbl(tCount).FURTHERCREDITNAME 				:= tUHBankDetailsRec.FURTHERCREDITNAME;
					l_utdtxn04.v_txnsettlementtbl(tCount).FURTHERCREDITACCTNO 				:= tUHBankDetailsRec.FURTHERCREDITACCTNO;
					l_utdtxn04.v_txnsettlementtbl(tCount).REFERENCE1 						:= tUHBankDetailsRec.REFERENCE1;
					l_utdtxn04.v_txnsettlementtbl(tCount).REFERENCE2 						:= tUHBankDetailsRec.REFERENCE2;
				END IF;
				--Jayita start changes for FCIS6.5 ITR2 SCF#36
				l_utdtxn04.v_txnsettlementtbl(tCount).CheckStatus 						:= 'N';
				--Jayita end changes for FCIS6.5 ITR2 SCF#36
				--Sushree End
				--Manisha GO start 
				IF NVL(tCommonDealingDate,'~') = 'N' THEN 
					l_utdtxn04.v_txnsettlementtbl(tCount).Exchangeratesource:= l_utdtxn04.v_consolidatedtxntbl.SourceId;
				    l_utdtxn04.v_txnsettlementtbl(tCount).PAYMENTFBCTXNAMOUNT := 0;    
				ELSIF NVL(tCommonDealingDate,'~') = 'Y' THEN 
					IF l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS  = 'C' THEN 
						Dbg('Coming Inside Txnsettlement Assignment For C');
						l_utdtxn04.v_txnsettlementtbl(tCount).PAYMENTFBCTXNAMOUNT:= l_utdtxn04.v_consolidatedtxntbl.AMOUNTAPPLIED;
						l_utdtxn04.v_txnsettlementtbl(tCount).Exchangeratesource := l_utdtxn04.v_consolidatedtxntbl.SourceId;
						l_utdtxn04.v_txnsettlementtbl(tCount).exchangerate:= l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED  ;
						Dbg('l_utdtxn04.v_txnsettlementtbl(tCount).PAYMENTFBCTXNAMOUNT -->'||l_utdtxn04.v_txnsettlementtbl(tCount).PAYMENTFBCTXNAMOUNT);
						Dbg('l_utdtxn04.v_txnsettlementtbl(tCount).exchangerate---->'||l_utdtxn04.v_txnsettlementtbl(tCount).exchangerate);

						
					ELSIF l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATESTATUS  = 'I' THEN 
						Dbg('Inside Else');
						l_utdtxn04.v_txnsettlementtbl(tCount).Exchangeratesource := l_utdtxn04.v_consolidatedtxntbl.SourceId;
						l_utdtxn04.v_txnsettlementtbl(tCount).PAYMENTFBCTXNAMOUNT := 0;
						l_utdtxn04.v_txnsettlementtbl(tCount).exchangerate:= l_utdtxn04.v_consolidatedtxntbl.EXCHANGERATEAPPLIED;
						Dbg('l_utdtxn04.v_txnsettlementtbl(tCount).PAYMENTFBCTXNAMOUNT -->'||l_utdtxn04.v_txnsettlementtbl(tCount).PAYMENTFBCTXNAMOUNT);
						Dbg('l_utdtxn04.v_txnsettlementtbl(tCount).exchangerate---->'||l_utdtxn04.v_txnsettlementtbl(tCount).exchangerate);
					--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
					ELSE
						Dbg('Inside Else');
					--FCIS_12.4.0.-0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends	
					END IF;
				--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
					ELSE
						Dbg('Inside Else');
					--FCIS_12.4.0.-0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends	
				END IF;
				--Manisha GO End
				dbg('---------------12---------------');
				/* call the spBlindAuthorise to authorise the record */
				---AG/Live#39 10/05/2005 Start
				-- To ensure that transactions gets inserted in ConsolidatedTxnTbl.
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--PkgAuthorise.pkgCommitFlag                                         	:= 'Y';
				pkgCommitFlag 															:= 'Y';
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				---AG/Live#39 10/05/2005 End
				-- Nagarajan Starts Changes on 25 Aug 2006 SICREDI/PWT-UT/020
 				pkgTransactionDAL.spGetTxnProcessingInfo(l_utdtxn04.v_consolidatedtxntbl.FundID,
														 l_utdtxn04.v_consolidatedtxntbl.TransactionType,
														 l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
														 opTxnProcessingRules,
														 pkgError);
				IF l_utdtxn04.v_consolidatedtxntbl.PaymentMode = 'T' THEN
					IF pkgTransactionBll.sfApplicableAccTypeChk(opTxnProcessingRules.ApplicableAccountTypes, l_utdtxn04.v_txnsettlementtbl) = FALSE THEN
						opErrorCode   := 'E-ACCTYPEALLOW';
						opErrorNumber := 30054;
						opErrorMsg    := 'Unit Holder''s Bank Account Type is not applicable for the Fund and Transaction type.';
						pr_log_error(g_function_id, g_Source, opErrorCode, opErrorMsg); --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016
						RAISE BODExcep;
					END IF;
				END IF;
				-- Nagarajan Ends Changes on 25 Aug 2006 SICREDI/PWT-UT/020
				-- Nagarajan Starts Changes on 18 Aug 2006 FCIS 6.4 SICREDI/PWT-UT/022
				l_utdtxn04.v_consolidatedtxntbl.LOCKINPERIODFORGAIN := NULL;
				IF l_utdtxn04.v_consolidatedtxntbl.TransactionType = '02' THEN
					pkgTransactionDAL.spGetGeneralOperatingRulesInfo(l_utdtxn04.v_consolidatedtxntbl.FundID,
																	 l_utdtxn04.v_consolidatedtxntbl.TransactionDate,
																	 opGenOprRulesRec,
																	 pkgError);
					--Harish@UAT/1195 Changes 25-AUG-20 Starts
					DBG('OFSHK Inside pkgTransactionDAL.spGetGeneralOperatingRulesInfo call.');
					DBG('OFSHK opGenOprRulesRec.DefaultLockInPeriodForGain: '||opGenOprRulesRec.DefaultLockInPeriodForGain);
					--Harish@UAT/1195 Changes 25-AUG-20 Ends																	 
					IF opGenOprRulesRec.AgeingBasedOn = 'I' THEN
						l_utdtxn04.v_consolidatedtxntbl.LOCKINPERIODFORGAIN := opGenOprRulesRec.DefaultLockInPeriodForGain;
					END IF;
				END IF;
				-- Nagarajan Ends Changes on 18 Aug 2006 FCIS 6.4 SICREDI/PWT-UT/022

				--Jayalakshmi, Start Changes on 26-Oct-2006, FCIS6.4/ITR2/SICREDI/SCF#57
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
				--tTxnAddInfoData.ScripBased  :=    0;
				pkgTransactionBll.pkgTxnAddInfo.ScripBased := 0;
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				--Jayalakshmi, End Changes on 26-Oct-2006, FCIS6.4/ITR2/SICREDI/SCF#57
				-- Start Sathiss  FCIS7.1, HSBC-GTAP 3.2, IUT, 16-May-2007
				FOR eachTxnDetails IN cur_TxnDetails(EachRec.TransactionNumber)
				LOOP
					dbg('eachTxnDetails.RetainAgeing' || to_char(eachTxnDetails.RetainAgeing));
					--Jose@HSBC FCIS6.5 UAT/1713 starts changes
					--tTxnTxnDetailsTbl   :=  eachTxnDetails;
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
					--"pkgTransactionStructures.pkgDefaultTxnDetailsTbl" will be replaced by "l_utdtxn04.v_txndetailstbl"
					--pkgTransactionStructures.pkgDefaultTxnDetailsTbl                         :=    eachTxnDetails;
					l_utdtxn04.v_txndetailstbl := eachTxnDetails;
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
				--Jose@HSBC FCIS6.5 UAT/1713 ends changes
				END LOOP;
				-- End Sathiss  FCIS7.1, HSBC-GTAP 3.2, IUT, 16-May-2007

				--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/524 - 14-Oct-2004 - Start)
				dbg('B4 GO Check ipGOOrNot ' || ipGOOrNot);
				IF NVL(ipGOOrNot, -1) = -1 THEN
					dbg('sal came here 1');
					--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/524 - 14-Oct-2004 - End)
					/* call the spBlindAuthorise to authorise the record */
					--dbg('tClearingTblRec.CHEQUEAMOUNT :' ||tClearingTblRec.CHEQUEAMOUNT);
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
					--commenting the below as kernel/java doesnt support the below for transaction generation
					/*
                    IF NOT pkgauthorise.sfblindauthoriserecord( l_utdtxn04.v_consolidatedtxntbl
                                                                , tClearingTblRec
                                                                , 1
                                                                , l_utdtxn04.v_consolidatedtxntbl.TransactionType
                                                                , tbltxncert
                                                                --Jayalakshmi, Start Changes on 26-Oct-2006, FCIS6.4/ITR2/SICREDI/SCF#57
                                                                --,0
                                                                ,tTxnAddInfoData
                                                                --Jayalakshmi, End Changes on 26-Oct-2006, FCIS6.4/ITR2/SICREDI/SCF#57
                                                                , l_utdtxn04.v_txnintermediarytbl
                                                                , tbldelivery
                                                                , tbltxncerdet
                                                                , opErrorCode
                                                                , opErrorMsg
                                                                , opErrorNumber
                                                                , opErrorTable
                                                                , l_utdtxn04.v_consolidatedtxntbl.TransactionNumber
                                                                --START Prasanna 01-Mar-2004.FCIS5.5 9NT202 SCF#1 ITR1
                                                                --Girish, FCIS 5.5 AFS/69, Transaction Cancellation enhancements, 22-Feb-2004, Start
                                                                --Shirish   18/12/2004 FCIS5.10 AFS Specific Pseudo Switch Details related changes Start
                                                                ,l_utdtxn04.v_overridereturnvaluestbl
                                                                --,tLoadOverrideRec
                                                                --,tDerivedLoadOverrideRec
                                                                ,l_utdtxn04.v_derivedoverrideretvaltbl
                                                                --Shirish   18/12/2004 FCIS5.10 AFS Specific Pseudo Switch Details related changes Start
                                                                --Girish, FCIS 5.5 AFS/69, Transaction Cancellation enhancements, 22-Feb-2004, End
                                                                --Raman Starts Changes on 16-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
                                                                ,l_utdtxn04.v_txnsettlementtbl
                                                                --Raman Ends Changes on 16-Apr-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
                                                                --END Prasanna 01-Mar-2004.FCIS5.5 9NT202 SCF#1 ITR1
                                                                -- Start Sathiss  FCIS7.1, HSBC-GTAP 3.2, IUT, 16-May-2007
                                                                ,pkgAuthorise.pkgDefaultDocument
                                                                ,pkgTransaction.pkgDefaultPseudoSwitchDet
                                                                --Vazeem@HSBC Added during Retro of Lot History Changes Start.
                                                                ,pkgTransaction.pkgDefaultLoadOvrRdDet
                                                                ,pkgTransaction.pkgDefaultDerLoadOvrdDet
                                                                --Vazeem@HSBC Added during Retro of Lot History Changes End.
                                                                ,pkgTransaction.PkgTxnAddInfo
                                                                ,pkgTransactionStructures.pkgKYCTxnType
                                                                --Jose@HSBC FCIS6.5 UAT/1713 starts changes
                                                                --,tTxnTxnDetailsTbl
                                                                ,l_utdtxn04.v_txndetailstbl
                                                                --Jose@HSBC FCIS6.5 UAT/1713 ends changes
                                                                -- End Sathiss  FCIS7.1, HSBC-GTAP 3.2, IUT, 16-May-2007
                                                                ) THEN
                            dbg('Error during call to pkgauthorise.sfblindauthoriserecord');
                            dbg('Error Code Is :'||opErrorCode);
                            dbg('Error Msg Is  :'||opErrorMsg);
                            raise BODExcep;
                    END IF;
                    */
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #74 :: Javeed :: 17-Aug-2016 :: Start
					dbg('Checking stop code validation here');
					dbg('l_utdtxn04.v_consolidatedtxntbl.UnitHolderID..'||l_utdtxn04.v_consolidatedtxntbl.UnitHolderID);
					dbg('l_utdtxn04.v_consolidatedtxntbl.FundId..'||l_utdtxn04.v_consolidatedtxntbl.FundId);
					dbg('l_utdtxn04.v_consolidatedtxntbl.Transactiondate..'||l_utdtxn04.v_consolidatedtxntbl.Transactiondate);
					dbg('l_utdtxn04.v_consolidatedtxntbl.TransactionType..'||l_utdtxn04.v_consolidatedtxntbl.TransactionType);
					dbg('l_utdtxn04.v_consolidatedtxntbl.RefType..'||l_utdtxn04.v_consolidatedtxntbl.RefType);
					dbg('l_utdtxn04.v_consolidatedtxntbl.Communicationmode..'||l_utdtxn04.v_consolidatedtxntbl.Communicationmode);

					--FDD_FCIS_12.4.0.0.0$HSBCHK_R9_Status Codes_V1 :: SAGAR :: 10-JAN-2019
					-- Added pkgValidateUHStopAcc_Custom pkg as moving standalone sfValidateUHStopAccount_Custom to pkg :: SAGAR :: 10-JAN-2019
					--IF NOT sfValidateUHStopAccount_Custom(ipUnitholderID    => l_utdtxn04.v_consolidatedtxntbl.UnitHolderID
					IF NOT pkgValidateUHStopAcc_Custom.sfValidateUHStopAccount_Custom(ipUnitholderID    => l_utdtxn04.v_consolidatedtxntbl.UnitHolderID
													  ,ipFundId         => l_utdtxn04.v_consolidatedtxntbl.FundId
													  ,ipTxnDate        => l_utdtxn04.v_consolidatedtxntbl.Transactiondate
													  ,ipCalledFrom     => 'TXN'
													  ,opErrorCode      => tErrorCode
													  ,opErrorDesc      => tErrorDesc
													  ,opRestriction    => opRestriction
													  ,ipTransactionType=> l_utdtxn04.v_consolidatedtxntbl.TransactionType
													  ,ipRefType        => l_utdtxn04.v_consolidatedtxntbl.RefType
													  ,ipComMode        => l_utdtxn04.v_consolidatedtxntbl.Communicationmode
													  ,referenceNumber  => l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber  --FCIS_12.1.0.0.0$0$HSBCHK_R9 :: IUT :: #109 :: Chandra :: 12-Feb-19 ::  changes
													  ) 
					THEN
						Dbg('Failed in pkgValidateUHStopAcc_Custom.sfValidateUHStopAccount_Custom when called from pkgtxnbll_custom for transactionnumber= '||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.transactionnumber);
					ELSE
						Dbg('opRestriction--->'||opRestriction);
						IF opRestriction = '1' THEN
							-- Error...
							pkgError.ErrorCode      := tErrorCode;
							pkgError.Description    := tErrorDesc;
							pkgError.ErrorNumber    := 20348 ;
							pkgError.ProcedureName  := 'spValidateTransaction';
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: <IUT1> :: #<IssueNumber:760> :: <Devanshu Litoria> :: <30-June-2016> :: Start

							SPSTRINGDELIMITER(tErrorDesc, '~', tTbl, tCountSplit);
							IF tCountSplit > 0 THEN
								FOR I IN tTbl.FIRST .. tTbl.LAST
								LOOP
									pr_log_error(g_function_id,g_Source,tErrorCode,tTbl(I));
								END LOOP;
								RAISE BODExcep;
							END IF;
							--FCIS_12.1.0.0.0$HSBCHK_R1 :: <IUT1> :: #<IssueNumber:760> :: <Devanshu Litoria> :: <30-June-2016> :: End
						END IF;
					END IF;
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1 :: #74 :: Javeed :: 17-Aug-2016 :: End

          			Dbg ('sal came here 2');
					pkgtransaction.pkgcommitflag                   			:= 'Y';
					pkgTransactionBll.pkgTxnAddInfo.AutoAuthFnCode 			:= 'BULKUPLOAD';
					pkgTransactionBll.pkgTxnAddInfo.adjustmenttxn  			:= 'N';
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #825 :: Salonee :: 22-Jul-2016 :: Start
					pkgTransactionBll.pkgTxnAddInfo.CalledFrom         		:= 'S';
					--commented as not required
					--pkgTransactionBll.pkgTxnAddInfo.CalledFrom         	:= 'P';
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #825 :: Salonee :: 22-Jul-2016 :: End
					pkgTransactionBll.pkgTxnAddInfo.confirmtransaction 		:= TRUE;
					pkgTransactionBll.pkgTxnAddInfo.DoNonTaxLimitCheck 		:= FALSE;
					pkgTransactionBll.pkgTxnAddInfo.TxnMode					:= 1; --Jaison - If not filled then code would not execute in spcmngetpricedates_h_custom.prc

					dbg('Before calling pkgTxnBll_Custom.spSetTxnCustomData to insert in custom layer');
					pkgTxnBll_Custom.spSetTxnCustomData(l_utdtxn04_Custom);

					pkgTxnBll_Custom.pkgPSCalledFrom	:= 'NONNOTIONALPSEUDO'; --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #821/#825 :: Salonee :: 12-Jul-2016
					--FCIS_12.4.0.0.0$HSBCHK_R13 - Keerthi :: RIS Load Override:: 25-Feb-2020 :: changes starts
					Dbg('l_utdtxn04.V_ConsolidatedTxnTbl.TRANSACTIONTYPE ->'||l_utdtxn04.V_ConsolidatedTxnTbl.TRANSACTIONTYPE);
					Dbg('l_utdtxn04.V_ConsolidatedTxnTbl.REFTYPE ->'||l_utdtxn04.V_ConsolidatedTxnTbl.REFTYPE);
					IF l_utdtxn04.V_ConsolidatedTxnTbl.REFTYPE = '44' AND l_utdtxn04.V_ConsolidatedTxnTbl.TransactionType = '02' THEN
						IF NOT PKGINITLOADVAR.SPINITIALIZE(
														   l_utdtxn04.V_ConsolidatedTxnTbl.FundID,
														   NVL(l_utdtxn04.V_ConsolidatedTxnTbl.TOFUNDID,
														   l_utdtxn04.V_ConsolidatedTxnTbl.SUBSCRIPTIONFUNDID),
														   l_utdtxn04.V_ConsolidatedTxnTbl.UNITHOLDERID,
														   l_utdtxn04.V_ConsolidatedTxnTbl.BRANCHCODE,
														   l_utdtxn04.V_ConsolidatedTxnTbl.AGENTCODE,
														   'UT',
														   l_utdtxn04.V_ConsolidatedTxnTbl.TRANSACTIONDATE,
														   l_utdtxn04.V_ConsolidatedTxnTbl.TRANSACTIONTYPE,
														   l_utdtxn04.V_ConsolidatedTxnTbl.TRANSACTIONMODE,
														   l_utdtxn04.V_ConsolidatedTxnTbl.COMMUNICATIONMODE,
														   l_utdtxn04.V_ConsolidatedTxnTbl.GROSSORNET,
														   l_utdtxn04.V_ConsolidatedTxnTbl.TRANSACTIONSUBTYPE,
														   pkgGlobal.ModuleId,
														   l_utdtxn04.V_ConsolidatedTxnTbl.TransactionCurrencyAmount,
														   l_utdtxn04.V_ConsolidatedTxnTbl.UNITSAPPLIED,
														   l_utdtxn04.V_ConsolidatedTxnTbl.PERCENTAPPLIED,
														   l_utdtxn04.V_ConsolidatedTxnTbl.TRANSACTIONCURRENCY,
														   PKGGLOBAL.APPDATE,
														   PKGGLOBAL.APPDATE,
														   PKGGLOBAL.APPDATE,
														   ipKEYSTRING,
														   l_utdtxn04.V_ConsolidatedTxnTbl.REFTYPE,
														   OPERRORCODE,
														   OPERRORMSG,
														   OPERRORNUMBER,
														   l_utdtxn04.V_ConsolidatedTxnTbl.REFERENCENUMBER,
														   'UT',
														   NULL,
														   NULL,
														   NULL
														   )
						THEN
							Dbg('Error while intialising load related variables...');
						END IF;
						SPGETLOADOVERRIDETEMPINFO(ipKEYSTRING,
											  l_utdtxn04.V_ConsolidatedTxnTbl.FUNDID,
											  'F',
											  NVL(l_utdtxn04.V_ConsolidatedTxnTbl.TOFUNDID,l_utdtxn04.V_ConsolidatedTxnTbl.SUBSCRIPTIONFUNDID),
											  l_utdtxn04.V_ConsolidatedTxnTbl.TRANSACTIONDATE,
											  l_utdtxn04.V_ConsolidatedTxnTbl.TRANSACTIONTYPE,
											  l_utdtxn04.V_ConsolidatedTxnTbl.REFTYPE,
											  'A',
											  OPERRORCODE,
											  OPERRORNUMBER,
											  OPERRORMSG,
											  'N',
											  'FALSE'
											  );
						IF OPERRORCODE <> 'I-SUCCESS' THEN
							Dbg('Error while deriving load for the txn..');
						ELSIF PkgTransactionStructures.PkLoadOvdInfoTempTbl.COUNT >0 THEN
							DBG('in when load override is given');
							Dbg('EachRec.ReferenceNumber ->'||EachRec.ReferenceNumber);
							DBG('PkgTransactionStructures.PkLoadOvdInfoTempTbl.COUNT is ' ||PkgTransactionStructures.PkLoadOvdInfoTempTbl.COUNT);
							l_IdxOv	:=	PkgTransactionStructures.PkLoadOvdInfoTempTbl.FIRST;
							WHILE(l_IdxOv IS NOT NULL)
							LOOP
								--fetching the overriden value if maintained in UTDLOVSI
								BEGIN
									SELECT 	OverrideReturnValue
									INTO    tOverrideReturnValue
									FROM    LoadOverrideSIDetTbl_Custom a,
											LoadOverrideSIHdrTbl_Custom b
									WHERE   a.SIID  		= b.SIID
									AND 	a.SIID 			= EachRec.ReferenceNumber
									AND     a.FundID 		= PkgTransactionStructures.PkLoadOvdInfoTempTbl(l_IdxOv).FundID
									AND     a.LoadID		= PkgTransactionStructures.PkLoadOvdInfoTempTbl(l_IdxOv).LoadID
									AND     b.Record_stat 	= 'O'
									AND     b.Once_Auth	  	=	'Y'
									;
									Dbg('tOverrideReturnValue ->'||tOverrideReturnValue);
									l_utdtxn04.V_OVERRIDERETURNVALUESTBL(l_IdxOv).LoadID				:= PkgTransactionStructures.PkLoadOvdInfoTempTbl(l_IdxOv).LoadID;
									l_utdtxn04.V_OVERRIDERETURNVALUESTBL(l_IdxOv).FundID 				:= PkgTransactionStructures.PkLoadOvdInfoTempTbl(l_IdxOv).FundID;
									l_utdtxn04.V_OVERRIDERETURNVALUESTBL(l_IdxOv).GroupID				:= 'DEFGRP';
									l_utdtxn04.V_OVERRIDERETURNVALUESTBL(l_IdxOv).UnitholderID 			:= l_utdtxn04.V_ConsolidatedTxnTbl.UnitholderID;
									l_utdtxn04.V_OVERRIDERETURNVALUESTBL(l_IdxOv).ChangeType   			:= 'R';
									l_utdtxn04.V_OVERRIDERETURNVALUESTBL(l_IdxOv).ChangeValue  			:= tOverrideReturnValue;
									Dbg('PkgTransactionStructures.PkLoadOvdInfoTempTbl(l_IdxOv).ProjectedReturnValue ->'||PkgTransactionStructures.PkLoadOvdInfoTempTbl(l_IdxOv).ProjectedReturnValue);
									l_utdtxn04.V_OVERRIDERETURNVALUESTBL(l_IdxOv).ProjectedReturnValue 	:= PkgTransactionStructures.PkLoadOvdInfoTempTbl(l_IdxOv).ProjectedReturnValue;
									l_utdtxn04.V_VERRIDERETURNVALUESTBL__A(l_IdxOv).LoadID 				:= PkgTransactionStructures.PkLoadOvdInfoTempTbl(l_IdxOv).LoadID;
								EXCEPTION
									WHEN NO_DATA_FOUND THEN
										Dbg('No maintenance in UTDLOVSI..');
									WHEN OTHERS THEN
										Dbg('No maintenance in UTDLOVSI..'||SQLERRM);
								END;
								l_IdxOv	:= PkgTransactionStructures.PkLoadOvdInfoTempTbl.NEXT(l_IdxOv);
							END LOOP;
						--FCIS_12.4.0.0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Starts
						ELSE
							Dbg('Inside Else');
						--FCIS_12.4.0.-0.0$HSBCHK_R13 - Yogesh :: 27/03/2020 :: Ends	
						END IF;
					END IF;
					--FCIS_12.4.0.0.0$HSBCHK_R13 - Keerthi :: RIS Load Override:: 25-Feb-2020 :: changes ends
					IF NOT pkgTransaction.fn_gen_transaction(l_utdtxn04, opErrorCode, opErrorMsg) THEN
						Dbg ('Error Code Is :' || opErrorCode);
						Dbg ('Error Msg Is  :' || opErrorMsg);
						RAISE BODExcep;
					END IF;
					Dbg ('Inserted the same in the Custom layer also ' || l_utdtxn04_Custom.v_constxncustom.TransactionNumber);
					Dbg ('~~~~~Output txn no. after PS ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber);
					
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
					--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
					--Prathish@AFS-CR91 - 22-Apr-2006 - Start
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start --need to be rechecked
					--the insertion in the following table has been commented as unable to find the use of the same
					/*
                    INSERT INTO TransactionCustRiskProfileTbl
                    (
                        CUSTIDNUMBER,
                        CUSTIDPLACEOFISSUE,
                        CUSTIDTYPE,
                        CUSTRISKCODE,
                        CUSTRISKREVIEWDATE,
                        FUNDRISKCODE,
                        RCRPINDICATOR,
                        ReferenceNumber,
                        RISKCIFNUMBER,
                        RISKSOURCECODE,
                        TransactionNumber)
                        SELECT CUSTIDNUMBER,
                        CUSTIDPLACEOFISSUE,
                        CUSTIDTYPE,
                        CUSTRISKCODE,
                        CUSTRISKREVIEWDATE,
                        FUNDRISKCODE,
                        RCRPINDICATOR,
                        b.ReferenceNumber,
                        RISKCIFNUMBER,
                        RISKSOURCECODE,
                        b.TransactionNumber
                    FROM     TransactionCustRiskProfileTbl a,
                            ConsolidatedTxnTbl            b
                    WHERE     a.TransactionNumber = b.ReferenceNumber AND
                            b.TransactionType = '02' AND b.RefType = 'PS' AND
                            a.TransactionNumber =
                            l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber AND
                            b.OldTransactionNumber IS NULL AND NOT EXISTS
                                                                (SELECT 1
                                                                FROM TransactionCustRiskProfileTbl c
                                                                WHERE c.ReferenceNumber =
                                                                l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber AND
                                                                c.TransactionNumber = b.TransactionNumber);
                    */
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
					--Prathish@AFS-CR91 - 22-Apr-2006 - End

					Dbg ('l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber ' || l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber);
					--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Starts
					IF l_utdtxn04.V_CONSOLIDATEDTXNTBL.REFTYPE ='44' THEN
						DBG(' SI switch in leg details ');
						--Sriram@HSBC UAT/307 Changes 12-Feb-2018 STARTS
						--TLOOPVARIABLE	:= TLOOPVARIABLE +1 ;
						TSWIBACKFUNDID	:= NULL;
						TSWIBACKYIELDPERCENT := NULL;
						--Sriram@HSBC UAT/307 Changes 12-Feb-2018 ENDS
						BLNPOPAUTOSWITCHTBL := FALSE ;
						TTOFUNDID 		:= NULL;
						BEGIN
							SELECT SWIBACKFUNDID, SWIBACKYIELDPERCENT, TOFUNDID
							--Sriram@HSBC UAT/307 Changes 12-Feb-2018 STARTS
							--INTO AUTOSWIBACKDETAILS(TLOOPVARIABLE).SWIBACKFUNDID ,
							--	 AUTOSWIBACKDETAILS(TLOOPVARIABLE).SWIBACKYIELDPERCENTAGE,
							INTO TSWIBACKFUNDID, TSWIBACKYIELDPERCENT,
							--Sriram@HSBC UAT/307 Changes 12-Feb-2018 ENDS
								 TTOFUNDID
							FROM SIMASTERTBL
							WHERE SIID= EACHREC.REFERENCENUMBER
							AND SISTATUS ='A'
							AND ENABLEAUTOSWITCH ='Y'
							AND LATESTRULE =1
							AND SITYPE ='PS'
							AND TRANSACTIONTYPE ='03'
							AND ONCE_AUTH='Y';

							DBG('tToFundID :'||TTOFUNDID);
							DBG('l_utdtxn04.v_consolidatedtxntbl.FundID :'||l_utdtxn04.V_CONSOLIDATEDTXNTBL.FUNDID);
							IF l_utdtxn04.V_CONSOLIDATEDTXNTBL.FUNDID = NVL(TTOFUNDID,'~') THEN
								BLNPOPAUTOSWITCHTBL := TRUE;
							END IF;

							DBG(' Switch back details are maintained for SI ');
						EXCEPTION
						    WHEN NO_DATA_FOUND THEN
			                    DBG(' Do not populate autoswitchbacktransactiontbl ' ||SQLERRM);
								BLNPOPAUTOSWITCHTBL := FALSE;
							WHEN OTHERS THEN
								DBG(' Do not populate autoswitchbacktransactiontbl ' ||SQLERRM);
								BLNPOPAUTOSWITCHTBL := FALSE;
						END;
						IF BLNPOPAUTOSWITCHTBL THEN
							Dbg('Assigning auto switch details variables for the txn number ' || l_utdtxn04.V_CONSOLIDATEDTXNTBL.TRANSACTIONNUMBER);
							--Sriram@HSBC UAT/307 Changes 12-Feb-2018 STARTS
							TLOOPVARIABLE	:= TLOOPVARIABLE +1 ;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).SWIBACKFUNDID			:=	TSWIBACKFUNDID;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).SWIBACKYIELDPERCENTAGE :=	TSWIBACKYIELDPERCENT;
							--Sriram@HSBC UAT/307 Changes 12-Feb-2018 ends
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).TRANSACTIONNUMBER 	:= l_utdtxn04.V_CONSOLIDATEDTXNTBL.TRANSACTIONNUMBER;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).TRANSACTIONDATE 		:= l_utdtxn04.V_CONSOLIDATEDTXNTBL.TRANSACTIONDATE;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).REFERENCENUMBER 		:= EACHREC.REFERENCENUMBER;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).REFTYPE				:= '44';
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).TRANSACTIONTYPE		:= '02';
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).TARGETFUNDID 			:= l_utdtxn04.V_CONSOLIDATEDTXNTBL.FUNDID;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).UNITHOLDERID 			:= l_utdtxn04.V_CONSOLIDATEDTXNTBL.UNITHOLDERID;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).CIFNUMBER				:= EACHREC.CIFNUMBER;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).TRANSACTIONCURRENCY 	:= l_utdtxn04.V_CONSOLIDATEDTXNTBL.TRANSACTIONCURRENCY;

							IF l_utdtxn04.V_CONSOLIDATEDTXNTBL.PAYMENTMODE ='T' THEN
								AUTOSWIBACKDETAILS(TLOOPVARIABLE).SUBPAYMENTMODE 		:=	l_utdtxn04.V_CONSOLIDATEDTXNTBL.SUBPAYMENTMODE;
							END IF;

							AUTOSWIBACKDETAILS(TLOOPVARIABLE).AGENTCODE				:=	EACHREC.AGENTCODE;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).BRANCHCODE			:=	EACHREC.BRANCHCODE;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).MODULEID				:=	l_utdtxn04.V_CONSOLIDATEDTXNTBL.MODULEID;
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).ENABLEAUTOSWITCH 	    :=  'Y';
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).YIELDMET		 	    :=  'N';
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).EVENT		 	    	:=  'U';
							AUTOSWIBACKDETAILS(TLOOPVARIABLE).REMARKS	 	    	:=  'Auto switch back is enabled';
						END IF;

					END IF;


					DBG('~~~~~l_utdtxn04.v_consolidatedtxntbl.ProductId ' || l_utdtxn04.V_CONSOLIDATEDTXNTBL.PRODUCTID);
					IF l_utdtxn04.V_CONSOLIDATEDTXNTBL.PRODUCTID <> 'UT' THEN
						DBG('before inserting into PolicyFundTxnLinkTbl');
						DBG(' l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber     '||l_utdtxn04.V_CONSOLIDATEDTXNTBL.REFERENCENUMBER);
						DBG('l_utdtxn04.v_consolidatedtxntbl.transactionnumber      '||l_utdtxn04.V_CONSOLIDATEDTXNTBL.TRANSACTIONNUMBER);
						DBG(' l_utdtxn04.v_consolidatedtxntbl.FundID   '||l_utdtxn04.V_CONSOLIDATEDTXNTBL.FUNDID);
						DBG('eachrec.ReferenceNumber  '||EACHREC.REFERENCENUMBER);
						INSERT INTO POLICYFUNDTXNLINKTBL (POLICYTXNNUMBER,
												  TRANSACTIONNUMBER,
												  FUNDID,
												  ALLOTEDFLAG,
												  TOFUNDID,
												  TOUNITHOLDERID)
						VALUES (EACHREC.REFERENCENUMBER,
							  l_utdtxn04.V_CONSOLIDATEDTXNTBL.TRANSACTIONNUMBER,
							  l_utdtxn04.V_CONSOLIDATEDTXNTBL.FUNDID,
							  0,
							  NULL,
							  NULL);
					END IF;
					DBG('after inserting into PolicyFundTxnLinkTbl');
					--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Ends
					
					--FCIS_12.4.0.0.0$HSBCHK_R7 :: Tanmay :: Master Account Replication :: 21-June-2018 :: Start.
					DBG('Going to insert into Maprocesstxntbl_custom....');
					DBG(' l_utdtxn04.V_CONSOLIDATEDTXNTBL.Fundid'|| l_utdtxn04.V_CONSOLIDATEDTXNTBL.Fundid);
					BEGIN 
						Select NVL(MasterAccountApplicable,'N')	
						  Into tMasterAccount
						FROM FundPreferenceHdrTbl_Custom
						where FundId = l_utdtxn04.V_CONSOLIDATEDTXNTBL.Fundid
						and rownum<2;--Latest Rule and All is not put because we are assuming that MA will never change from Y to N. or N-Y.
						IF tMasterAccount = 'Y' Then
							BEGIN
								Select NVL(MasterAccountApplicable,'N')	
									Into tMasterAccount
								FROM FundPreferenceHdrTbl_Custom
								where FundId = EACHREC.Fundid
								and rownum<2;
							EXCEPTION
							WHEN NO_DATA_FOUND Then
								tMasterAccount :='N';
							WHEN OTHERS THEN 
								tMasterAccount :='N';	
							END;
						END IF;
							
					EXCEPTION 
					   WHEN NO_DATA_FOUND Then
						tMasterAccount :='N';
					   WHEN OTHERS THEN -- Only No data found should come.
						tMasterAccount :='N';
						
					END;
					
					IF l_utdtxn04.V_CONSOLIDATEDTXNTBL.REFTYPE ='PS' AND l_utdtxn04.V_CONSOLIDATEDTXNTBL.TransactionType='02' AND tMasterAccount = 'Y' Then
						IF NOT pkgCustomUtils_Custom.sfInsertIntoMasterAccount ('PS-IN-LEG',
																				l_utdtxn04.V_ConsolidatedTxnTbl.RefType,
																				l_utdtxn04.V_ConsolidatedTxnTbl.TransactionType,
																				l_utdtxn04.V_ConsolidatedTxnTbl.UnitholderId,
																				l_utdtxn04.V_ConsolidatedTxnTbl.FundId,
																				l_utdtxn04.V_ConsolidatedTxnTbl.TransactionNumber,
																				l_utdtxn04.V_ConsolidatedTxnTbl.ReferenceNumber,
																				l_utdtxn04.V_ConsolidatedTxnTbl.Mod_No,
																				tErrCd	,
																				tErrorDescription
																				) THEN
							DBG(tErrCd	);
							DBG(tErrorDescription);
							
						END IF;
					End If;
					--FCIS_12.4.0.0.0$HSBCHK_R7 :: Tanmay :: Master Account Replication :: 21-June-2018 :: End.
				
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #825 :: Salonee :: 22-Jul-2016 :: Start
					PKGCOUNT := PKGCOUNT + 1;
					DBG('pkgCount is : ' || PKGCOUNT);
					DBG('pkgCommitCounter is : ' || PKGCOMMITCOUNTER);
					IF PKGCOUNT >= PKGCOMMITCOUNTER THEN
						TBLRESULT := PKGBULKAUTHORIZE.SFINSERTTRANSACTIONDATA;
						DBG('pkgCount is greater than pkgCommitCounter...');
						PKGCOUNT := 0;
						IF NVL(PKGTRANSACTION.PKGCOMMITFLAG,'Y') = 'Y' THEN
							IF NOT TBLRESULT THEN
								DBG('Going to Rollback');
								ROLLBACK;
							ELSE
								DBG('committing');
								COMMIT;
							END IF;
						END IF;
					END IF;
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #825 :: Salonee :: 22-Jul-2016 :: End
					--Prathish@AFS-UAT5.5/524 - 14-Oct-2004 - Start
					--Raja End Retro FOR HSBC-SGP Migration on  04-Sep-2008 <<
				ELSE
					dbg('sal came here 3');
					dbg('ipTransactionNumber ' || ipTxnNum);
					tTxnNumber := 'PS' || SUBSTR(ipTxnNum, 3);
					--Vazeem@HSBC Temp Commented the code below during 6.3 Retro.
					dbg('tTxnNumber ' || tTxnNumber);
					dbg('SAL in spFmgGenPseudoSwitch_h_Custom while inserting in ConsolidatedTxnTempTbl');
					DELETE FROM ConsolidatedTxnTempTbl WHERE KeyString = tTxnNumber;
					INSERT INTO ConsolidatedTxnTempTbl
						(KeyString,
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
						 --Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
						 TransactionCurrencyAmount, --Vasuki@AFS-LIVE5.10/221 On 09/09/2005
						 --Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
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
						 --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
						 /*
                                                         CountUpdateSerial,
                                                         MakerID,
                                                         MakerDate,
                                                         CheckerID,
                                                         CheckerDate,
                                                         */
						 Mod_No,
						 Maker_ID,
						 Maker_Dt_Stamp,
						 Checker_ID,
						 Checker_Dt_Stamp,
						 --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
						 FromFundPriceBasis,
						 ToFundPriceBasis,
						 SettlementDate,
						 PaymentMode,
						 SubPaymentMode,
						 --Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
						 --PaymentType,
						 --DraweeBankCode,
						 --TransferBranchCode,
						 --TransferAccountType,
						 --TransferAccountCurrency,
						 --TransferAccountHolderName,
						 --TransferAccountNumber,
						 --TransferReferenceNumber,
						 --Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
						 GrossOrNet,
						 --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
						 --ClearingDate)
						 ClearingDate,
						 PriceCurrency)
					--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
					VALUES
						(tTxnNumber,
						 -1, --AcknowledgementPrinted  ,
						 -1, --ConfirmationPrinted   ,
						 -1, --SentToRegistrar     ,
						 'N', --AllotedFlag       ,
						 --Vazeem@HSBC FCIS6.5 UAT/2509 Start
						 --'DI', --CommunicationMode      ,
						 l_utdtxn04.v_consolidatedtxntbl.CommunicationMode,
						 --Vazeem@HSBC FCIS6.5 UAT/2509 End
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
						 --Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
						 l_utdtxn04.v_consolidatedtxntbl.AmountApplied, --Vasuki@AFS-LIVE5.10/221 On 09/09/2005 - equal to AmountApplied since GOs are in FBC...
						 --Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
						 l_utdtxn04.v_consolidatedtxntbl.AmountApplied,
						 NULL,
						 l_utdtxn04.v_consolidatedtxntbl.FromPriceDate,
						 NULL,
						 NULL,
						 NULL,
						 l_utdtxn04.v_consolidatedtxntbl.UnitHolderID,
						 l_utdtxn04.v_consolidatedtxntbl.ToUnitholderID,
						 NULL,
						 l_utdtxn04.v_consolidatedtxntbl.AgentCode,
						 l_utdtxn04.v_consolidatedtxntbl.BranchCode,
						 l_utdtxn04.v_consolidatedtxntbl.ModuleID,
						 --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1558 :: Jaspreet :: 8-August-2016 :: Start
						 -- 0,
							1,
						 --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1558 :: Jaspreet :: 8-August-2016 :: End
						 --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
						 /*
                                                         l_utdtxn04.v_consolidatedtxntbl.MakerID,
                                                         l_utdtxn04.v_consolidatedtxntbl.MakerDate,
                                                         */
						 l_utdtxn04.v_consolidatedtxntbl.Maker_ID,
						 l_utdtxn04.v_consolidatedtxntbl.Maker_Dt_Stamp,
						 --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
						 'SYSTEM',
						 --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
						 --l_utdtxn04.v_consolidatedtxntbl.CheckerDate,
						 l_utdtxn04.v_consolidatedtxntbl.Checker_Dt_Stamp,
						 --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
						 l_utdtxn04.v_consolidatedtxntbl.FromFundPriceBasis,
						 NULL,
						 l_utdtxn04.v_consolidatedtxntbl.SettlementDate,
						 l_utdtxn04.v_consolidatedtxntbl.PaymentMode,
						 l_utdtxn04.v_consolidatedtxntbl.SubPaymentMode,
						 --Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
						 --tconsolidatedtxntblrec.PaymentType,
						 --tconsolidatedtxntblrec.DraweeBankCode,
						 --tconsolidatedtxntblrec.TransferBranchCode,
						 --tconsolidatedtxntblrec.TransferAccountType,
						 --tconsolidatedtxntblrec.TransactionCurrency,
						 --tconsolidatedtxntblrec.TransferAccountHolderName,
						 --tconsolidatedtxntblrec.TransferAccountNumber,
						 --NULL,
						 --Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
						 l_utdtxn04.v_consolidatedtxntbl.GrossOrNet,
						 --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: Start
						 --NULL);
						 NULL,
						 l_utdtxn04.v_consolidatedtxntbl.PriceCurrency);
					--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Currency of Expression Changes: Salonee :: 23-Jun-2011 :: End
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
					--Raja Start Retro FOR HSBC-SGP Migration on  04-Sep-2008 >>
					--Prathish@AFS-LIVE5.10/CR54 - 19-Sep-2005 - Start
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
						SELECT tTxnNumber, --GO Txn Number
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
							   --FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
							   --GoLoadDetailsTbl B,
							   --GOTxnMasterTbl   C
							   GOLoadDetailsTbl_Custom B,
							   GOTxnMasterTbl_Custom   C
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End
						 WHERE b.GoMasterTxnNo = tTxnNumber
						   AND c.TransactionNumber = tTxnNumber
						   AND b.FundID = c.SubscriptionFundID
						   AND a.LoadID = b.LoadID;
					--Prathish@AFS-LIVE5.10/CR54 - 19-Sep-2005 - End
				END IF; --IF NVL(ipGOOrNot, -1) = -1 THEN
				--*/--Vazeem@HSBC Temp Commented during 6.3 Retro.
				--Raja End Retro FOR HSBC-SGP Migration on 04-Sep-2008 <<
				--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/524 - 14-Oct-2004 - End )
				dbg('~~~~~Output txn after subscription ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber);
				--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS- UAT5.5/151 - 10-Jun-2004 - Start  )
			END IF; --IF tDistributorInstallation = 0 THEN
			--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS- UAT5.5/151 - 10-Jun-2004 - End)
		EXCEPTION
			--Soujanya FCIS 6.3 OMIA GAP OMIA/PWT/006 START 17/APR/2006
			--Start Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
			/*
            When LoopNext THEN
                NULL;
            */
			--End Shirish FCIS6.5 ITR2 SCF#34 -- reverting FCIS 6.3 OMIA GAP OMIA/PWT/006
			--Soujanya FCIS 6.3 OMIA GAP OMIA/PWT/006 END 17/APR/2006
			--Kernel FCIS_12.4.0.6.6 Patchset Changes 22-Oct-2018 Start
			WHEN TXNCCYAMTEXCP THEN
				DBG(' Inside TxnCCYAmtExcp ');
				UPDATE CONSOLIDATEDTXNTBL
				SET REMARKS = SUBSTR('Transaction currency amount of switch-in transaction is 0. So the in-leg transaction has not happened.'||REMARKS ,0,254)
				WHERE TRANSACTIONNUMBER = l_utdtxn04.v_consolidatedtxntbl.ReferenceNumber;
			--Kernel FCIS_12.4.0.6.6 Patchset Changes 22-Oct-2018 End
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
									   'spFmgGenPseudoSwitch_h_Custom');

				tTxnInErrorCounter := tTxnInErrorCounter + 1;

				--Sriram@HSBC UAT/307 Changes 12-Feb-2018 Starts
				--Sriram 12.4 Kernel Retro changes - 12-Feb-2018 STARTS
				DBG('In General Exception of spfmggeneratepseudoswitch: ' || SQLERRM);
				INSERT INTO MULTISWITCHERRORLOGTBL
				 (KEYSTRING,
				  WRAPPERTXNNUMBER,
				  UNITHOLDERID,
				  CIFNUMBER,
				  FUNDID,
				  ERRORCODE,
				  ERRORDESCRIPTION,
				  ERRORNUMBER,
				  ERRORPROCEDURE,
				  APPDATE,
				  DATETIMESTAMP)
				VALUES
				 (IPKEYSTRING,
				  EACHREC.REFERENCENUMBER,
				  EACHREC.UNITHOLDERID,
				  EACHREC.CIFNUMBER,
				  EACHREC.FUNDID,
				  OPERRORCODE,
				  OPERRORMSG,
				  NVL(PKGERROR.ERRORNUMBER, 7503),
				  NVL(PKGERROR.PROCEDURENAME, 'spfmggeneratepseudoswitch'),
				  IPAPPDATE,
				  SFGETLOCALTIME(IPMODULEID));
				--Sriram@HSBC UAT/307 Changes 12-Feb-2018 ENDS
				--Harish@UAT/1195 Changes 25-AUG-20 Starts		
				DBG('OFSHK In BODExcep EXCEPTION.');
				DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
				DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);			
				--Harish@UAT/1195 Changes 25-AUG-20 Ends		
			WHEN OTHERS THEN
				--Vazeem@HSBC FCIS6.3 UAT/256 Start
				--raise RetNext ;
				dbg('sal came here 66');
				dbg(' COMING HERE in Others ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber || opErrorCode);
				ROLLBACK TO NoUpdate;
				spInsertEodErrorLogTbl(EachRec.TransactionNumber,
									   'Psuedo Switch',
									   opErrorCode,
									   opErrorNumber,
									   opErrorMsg,
									   ipAppDate,
									   --FCIS_12.4.0.0.0$HSBCHK_R18 :: Sandhya Mupparaju :: FCIS14.4 Upgrade ::30-Sep-2020 :: Start
                                       --sfGetLocalTime(ipModuleID),
                                       SFGETLOCALTIME(L_UTDTXN04.V_CONSOLIDATEDTXNTBL.MODULEID),
                                       --FCIS_12.4.0.0.0$HSBCHK_R18 :: Sandhya Mupparaju :: FCIS14.4 Upgrade ::30-Sep-2020 :: End
									   'spFmgGenPseudoSwitch_h_Custom');

				tTxnInErrorCounter := tTxnInErrorCounter + 1;
				--Vazeem@HSBC FCIS6.3 UAT/256 End
				--Harish@UAT/1195 Changes 25-AUG-20 Starts		
				DBG('OFSHK In OTHERS EXCEPTION.');
				DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
				DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);			
				--Harish@UAT/1195 Changes 25-AUG-20 Ends						
		END;
	END LOOP;
	--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Starts
	Dbg('Auto switch details count :: ' || AUTOSWIBACKDETAILS.COUNT);
	IF AUTOSWIBACKDETAILS.COUNT > 0 THEN
		FORALL I IN AUTOSWIBACKDETAILS.FIRST.. AUTOSWIBACKDETAILS.LAST
		INSERT INTO AUTOSWITCHBACKTRANSACTIONTBL
		VALUES AUTOSWIBACKDETAILS(I);
	END IF;
	DBG(' Inserted the switch back transaction details into the table ');
	--FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanu Shree:: IUT1 #395 :: 01-Dec-2017 :: Ends
	dbg('sal came here 7');
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: Start
	--the following is new code, copied from kernel, commented as 1st needs to be verified whether required here OR not then only will be uncommented.
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #825 :: Salonee :: 22-Jul-2016 :: Start	--uncommented the below
	dbg('Going to call pkgbulkauthorize.sfInsertTransactionData outside the loop...');
	tBlResult := pkgbulkauthorize.sfInsertTransactionData;
	IF NVL(pkgTransaction.pkgCommitFlag,'Y') = 'Y' THEN
		IF NOT tBlResult THEN
			ROLLBACK;
		END IF;
	END IF;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #825 :: Salonee :: 22-Jul-2016 :: End
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Pseudo Switch :: Salonee :: 20-Mar-2016 :: End

	--Vazeem@HSBC FCIS6.3 UAT/256 Start
	--IF tTxnInErrorCounter = 0 THEN
	--        spInsertResultTbl('I-SUCCESS', NULL, 'BOD processing completed successfully', 'spFmgGeneratePseudoSwitch', ipKeyString, 20056);
	--ELSIF tTxnInErrorCounter > 0 THEN
	--        spInsertResultTbl('I-FAIL', NULL, 'BOD processing failed' , 'spFmgGeneratePseudoSwitch', ipKeyString, 20054);
	--END IF;
	spInsertResultTbl('I-SUCCESS',
					  NULL,
					  'PseudoSwitch Generation Completed With Errors FOR:' || tTxnInErrorCounter || 'Txn(s)',
					  'spFmgGenPseudoSwitch_h_Custom',
					  ipKeyString,
					  20056);
	--Vazeem@HSBC FCIS6.3 UAT/256 End

	dbg('sal came here 8');
	COMMIT;
	--Nagaraj N changes for FCIS 5.10 SCF#35 start
	dbg('after spFmgGenPseudoSwitch_h_Custom');
	--Nagaraj N changes for FCIS 5.10 SCF#35 end
	--Tarun@HSBC UAT/521 Changes 15-Jan-2019 Start
	--below value is retained while executing BBSwitchGen causing issue for BulkAuth Skip
	Dbg('Clearing GLOBAL variables');
	pkgTransactionBll.pkgTxnAddInfo.AutoAuthFnCode 			:= NULL;
	pkgTransactionBll.pkgTxnAddInfo.CalledFrom         		:= NULL;
	pkgTxnBll_Custom.pkgPSCalledFrom						:= NULL;
	pkgTxnBll_Custom.pkgBulkSkipKernel						:= NULL;
	pkgBulkAuthorize_h_Custom.pkgTxnCustomData				:= NULL;
	--Tarun@HSBC UAT/521 Changes 15-Jan-2019 End
	dbg('Exit spFmgGenPseudoSwitch_h_Custom');
EXCEPTION
	WHEN RetNext THEN
		dbg(' COMING HERE in RetNext (2) ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber || opErrorCode);
		ROLLBACK;
		spInsertResultTbl(opErrorCode, opErrorTable, opErrorMsg, 'spFmgGenPseudoSwitch_h_Custom', ipKeyString, opErrorNumber, NULL);

		--Girish, FCIS5.5 ITR2 SCF#51 30/Mar/2004 Start,
		COMMIT;
		--Girish, FCIS5.5 ITR2 SCF#51 30/Mar/2004 End
		dbg('RetNext');
		--Harish@UAT/1195 Changes 25-AUG-20 Starts		
		DBG('OFSHK In RetNext EXCEPTION.');
		DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
		DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);			
		--Harish@UAT/1195 Changes 25-AUG-20 Ends		
	WHEN OTHERS THEN
		dbg(' COMING HERE in last ecxeption ' || l_utdtxn04.v_consolidatedtxntbl.TransactionNumber || opErrorCode);
		--Dbg(DBMS_UTILITY.format_error_backtrace);
		ROLLBACK;
		Dbg ('Error in when others of spFmgGenPseudoSwitch_h_Custom');
		Dbg ('Err : ' || SQLERRM);
		--Dbg ('Line : ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
		opErrorCode   := 'E-SQLERR';
		opErrorTable  := NULL;
		opErrorMsg    := SUBSTR(SQLERRM, 1, 255);
		opErrorNumber := 20054;

		spInsertResultTbl(opErrorCode, opErrorTable, opErrorMsg, 'spFmgGenPseudoSwitch_h_Custom', ipKeyString, opErrorNumber, NULL);
		--Girish, FCIS5.5 ITR2 SCF#51 30/Mar/2004 Start,
		COMMIT;
		--Girish, FCIS5.5 ITR2 SCF#51 30/Mar/2004 End
		--Harish@UAT/1195 Changes 25-AUG-20 Starts		
		DBG('OFSHK In OTHERS EXCEPTION.');
		DBG(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
		DBG(DBMS_UTILITY.FORMAT_ERROR_STACK);			
		--Harish@UAT/1195 Changes 25-AUG-20 Ends		
END spFMGGenPseudoSwitch_h_Custom;
/