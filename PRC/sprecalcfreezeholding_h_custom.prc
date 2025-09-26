CREATE OR REPLACE PROCEDURE spRecalcFreezeholding_h_Custom
(
ipKeystring         SpResultTbl.Keystring%TYPE,
ipAppDate           DATE,
ipModuleId          ModuleProfileTbl.ModuleId%Type,
ipFundID            FundDividendDeclareTbl.FundID%TYPE := NULL,
ipDividendNumber	FundDividendDeclareTbl.DividendNumber%Type := NULL
--Prem@HSBC-FCIS6.5 UAT/1519 on 27-Mar-2008 Starts
,ipAMCID			FundDemoGraphicsTbl.AMCID%Type := NULL
--Prem@HSBC-FCIS6.5 UAT/1519 on 27-Mar-2008 Ends
)
IS

/***************************************************************************
**
**  This source is part of the Oracle FLEXCUBE Investor Services Software System
**  and is copyrighted by Oracle Financial Services Software Limited.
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
**  Copyright © 1995 - 2018 Oracle Financial Services Software Limited.
**
****************************************************************************
** File Name            : spRecalcFreezeholdings_h_Custom.sql
** Package Name         :
** Module               : FMG
**
** Description          : This stored procedure is used to re-calcluate freeze holdings for sending Dividend entitlement adjustment a/c entries
**                    	in case of increse/decrease in holdings

**
** Written by               : Sudhakar Reddy
** Date of creation         : 01-Apr-2005
**
** Change Log:
**************
**  Changed by      :
**  Change date     :
**  Reason      	:
**

**  Last Modified By        : Leela R
**  Last Modified On        : 24/Feb/2010
**  Last Modified Reason    : Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0)

****************************************************************************/

spErrorCode                 spResultTbl.ErrorCode%Type;
spErrorNum                  Number(10);
spErrorProc                 spResultTbl.ProcedureName%Type;
spErrorMsg                  spResultTbl.Description%Type;


TYPE pkgProcRecord IS RECORD (
    FundID              FundDemoGraphicsTbl.FundID%Type,
    PaymentNumber       IncomeDistributionRuleTbl.LastPaymentNumber%Type,
    CorporateActionType IncomeDistributionRuleTbl.CorporateActionType%Type
    );

TYPE pkgProcRecordArray IS TABLE OF pkgProcRecord INDEX BY BINARY_INTEGER;
pkgProcRecords  pkgProcRecordArray;


Cursor c_FundsForFreezeHoldings
IS
Select a.* FROM FundDividendDeclareTbl a, FundDemographicsTbl b
--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 Start
--WHERE a.DividendStatus = 5 AND UPPER(a.ProcessedType) = 'N'
WHERE a.DividendStatus = 5 
AND ((UPPER(a.ProcessedType) = 'Z' AND NVL(a.EarningsPerUnit, 1) = 0)
OR (UPPER(a.ProcessedType) = 'N' AND NVL(a.EarningsPerUnit, 0) > 0))
--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 End
--sushree FCIS6.5 Bermuda Phase 2 FS_FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 start
AND a.FundID = NVL(ipFundID,a.FundID)
AND a.dividendNumber = NVL(ipdividendNumber,a.DividendNumber)
--sushree FCIS6.5 Bermuda Phase 2 FS_FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 end
AND UPPER(a.DividendType) IN ('I', 'R') AND a.CorporateActionType = 'C'
AND UPPER (a.Once_Auth) = 'Y' -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 Start
--AND NVL(a.EarningsPerUnit, 0) > 0 AND a.Maker_ID <> 'MIGRATION'
AND a.Maker_ID <> 'MIGRATION'
--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 End
AND (ipAppDate - a.DividendDeclareDate) >= 0
AND b.FundId = a.FundId AND b.Once_Auth = 'Y' AND b.LatestRule <> 0
And FreezeHoldingsDate IS NOT NULL
And FreezeHoldingsDate <= ipAppDate
--Prem@HSBC-FCIS6.5 UAT/1519 on 27-Mar-2008 Starts
And	b.AMCID	= NVL(ipAMCID,b.AMCID)
--Prem@HSBC-FCIS6.5 UAT/1519 on 27-Mar-2008 Ends
--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 Start
--AND Exists (SELECT 1 FROM FundCalendarInfoTbl z WHERE z.FundId = a.FundId AND FundHoliday = 0)
--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 End
--FCIS_14.5.0.0.0$HSBCHK_Sprint6.6 :: GLOBALTA-14929 ::Mohit :: 1-AUG-2022 :: Starts 
--GTA Changes for picking up the correct txns based on segmentID
AND (
    (PKGGLOBAL.GTAENABLED = 0)
    OR
    (PKGGLOBAL.SEGMENTID ='FMG')
    OR
    (PKGGLOBAL.GTAENABLED = 1 AND b.FUNDID IN (SELECT FUNDID
                        FROM FUNDPREFERENCEHDRTBL
                        WHERE ONCE_AUTH = 'Y'
                        AND RECORD_STAT = 'O'
                        AND NVL(SEGMENTID, 'FMG') = PKGGLOBAL.SEGMENTID)
    )
  )
--FCIS_14.5.0.0.0$HSBCHK_Sprint6.6 :: GLOBALTA-14929 ::Mohit :: 1-AUG-2022 ::  End

order by a.FundID,a.CorporateActionType,a.DividendNumber;


CURSOR RecalDiv(pFundId FundDividendDeclareTbl.FundID%TYPE, ifreezeholdingsdate	FundDividendDeclareTbl.freezeholdingsdate%TYPE
--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 Start
,IpUnitsForFreezeHoldings Incomedistributionruletbl.Unitsforfreezeholdings%Type
)
--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 End
IS
SELECT UnitHolderID, SUM(UnitsIn) - SUM(UnitsOut) Units, ProductID, PolicyNumber
FROM UHBalledgerTbl a
--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 Start
--WHERE Fundid = pFundId AND TransactionDate <= ifreezeholdingsdate
WHERE Fundid = pFundId 
AND DECODE(IpUnitsForFreezeHoldings,'D',A.TRANSACTIONDATE,'U',A.DEALINGDATE,'A',EntryDate,'C',A.TRANSACTIONDATE,A.TRANSACTIONDATE) <= ifreezeholdingsdate
AND ((IpUnitsForFreezeHoldings='C' AND EXISTS (SELECT 1 FROM CONSOLIDATEDTXNTBL B
WHERE B.TRANSACTIONNUMBER = A.TRANSACTIONNUMBER
AND NVL(PROVISIONALFLAG,'C') = 'C')) OR IpUnitsForFreezeHoldings <>'C')
--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 End
--Harini Start Retro For HSBC-SGP Migration on 13/08/2008
--Anil@AFS-LIVE5.10/476 on 23-Mar-2007 Start 	>>
--fm accounts should not be allowed to either payout or reinvestment and hence we are excluding fm accounts
AND EXISTS (Select 1 From UnitholderInfotbl b
	    where b.UnitholderID = a.UnitholderID
	    -- And b.AuthRejectStatus = 'A' /*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016*/
	    And b.UhAccounttype <> 'FM')
--Anil@AFS-LIVE5.10/476 on 23-Mar-2007 End		<<
--Harini End Retro For HSBC-SGP Migration on 13/08/2008
GROUP BY UnitHolderID, ProductID, PolicyNumber;

CURSOR RecalDivPriceDate(pFundId FundDividendDeclareTbl.FundID%TYPE, ifreezeholdingsdate	FundDividendDeclareTbl.freezeholdingsdate%TYPE)
IS
SELECT UnitHolderID, SUM(UnitsIn) - SUM(UnitsOut) Units, ProductID, PolicyNumber
FROM UHBalledgerTbl a
WHERE Fundid = pFundId AND PriceDate <= ifreezeholdingsdate
--Harini Start Retro For HSBC-SGP Migration on 13/08/2008
--Anil@AFS-LIVE5.10/476 on 23-Mar-2007 Start 	>>
--fm accounts should not be allowed to either payout or reinvestment and hence we are excluding fm accounts
AND EXISTS (Select 1 From UnitholderInfotbl b
	    where b.UnitholderID = a.UnitholderID
	    -- And b.AuthRejectStatus = 'A' /*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016*/
	    And b.UhAccounttype <> 'FM')
--Anil@AFS-LIVE5.10/476 on 23-Mar-2007 End		<<
--Harini End Retro For HSBC-SGP Migration on 13/08/2008
GROUP BY UnitHolderID, ProductID, PolicyNumber;
--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 Start
--In cases where Units would have redeemed fully after the freeze holdings,UH Dividend units should be adjusted
--Having Sum(UnitsIn - UnitsOut) > 0;
--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 End

Cursor CurRecalHierarchy(pFundId 				FundDividendDeclareTbl.FundID%TYPE,
						 pUnitholderid  		ageinghierarchytbl.UnitholderId%Type,
						 pfreezeholdingsdate	FundDividendDeclareTbl.freezeholdingsdate%TYPE)
IS
Select unitholderid,fundid,sum(unitsalloted) unitbalance,Agentcode,Branchcode,Accountofficer,IFA
From ageinghierarchytbl a
Where FundID = pFundId
And   Unitholderid = pUnitholderId
And   PriceDate <= pfreezeholdingsdate
--Harini Start Retro For HSBC-SGP Migration on 13/08/2008
--Anil@AFS-LIVE5.10/476 on 23-Mar-2007 Start 	>>
--fm accounts should not be allowed to either payout or reinvestment and hence we are excluding fm accounts
AND EXISTS (Select 1 From UnitholderInfotbl b
	    where b.UnitholderID = a.UnitholderID
	    -- And b.AuthRejectStatus = 'A' /*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016*/
	    And b.UhAccounttype <> 'FM')
--Anil@AFS-LIVE5.10/476 on 23-Mar-2007 End		<<
--Harini End Retro For HSBC-SGP Migration on 13/08/2008
Group By unitholderid,fundid,Agentcode,Branchcode,Accountofficer,IFA
Having Sum(unitsalloted) > 0;

CURSOR CheckUH(pFundId FundDividendDeclareTbl.FundID%TYPE, iunitholder UHDividendBalanceTbl.UnitholderID%TYPE,idividendnumber  UHDividendBalanceTbl.DividendNumber%TYPE)
IS
SELECT UnitHolderID, UHSerialNumber
FROM UHDividendBalanceTbl
WHERE Fundid = pFundId AND UnitholderID =iunitholder AND DividendNumber = idividendnumber;

tunitholderid				UHDividendBalanceTbl.UnitHolderID%TYPE;
tUnitsForFreezeHoldings		IncomeDistributionRuleTbl.UnitsForFreezeHoldings%TYPE;
vSerialNo 					Number;
tUHBalanceRatio		 		UHDividendBalanceHierarchyTbl.Ratio%Type;

--Sudhakar@AFS-UAT5.10/50 on 19-Apr-2005 Start
tUHDivUnits 				UnitHolderFundTbl.UnitBalance%Type;
tUHBalUnits					UnitHolderFundTbl.UnitBalance%Type;
--Sudhakar@AFS-UAT5.10/50 on 19-Apr-2005 End

--sushree CR-2252 for HSBC (hierarchy details for default UH intermediary) start
tAgentCode				UhDividendBalanceHierarchyTbl.Agentcode%Type;
tBranchCode				UhDividendBalanceHierarchyTbl.BranchCode%Type;
tAccountOfficer				UhDividendBalanceHierarchyTbl.AccountOfficer%Type;
tIFA					UhDividendBalanceHierarchyTbl.IFA%Type;
tChkDefaultInt				CLIENTCTRYTBL.FUNCTIONAPPLICABLE%Type;
--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
tAccrualAmt					UHDividendBalanceTbl_Custom.AccrualAmt%TYPE;
--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
--Pranath@HSBC UAT/567 Changes 11-Apr-2019 Starts
l_Count					NUMBER;
tDivEQApplicable		GENERALOPERATINGRULESTBL.DIVIDENDEQAPPLICABLE%TYPE;
l_HisDone				VARCHAR2(1) := 'Y';			
--Pranath@HSBC UAT/567 Changes 11-Apr-2019 Ends
CURSOR c_UHIntermediaryDetails(IpUHID	Unitholdertbl.UnitholderID%Type)
IS
SELECT EntityId,EntityType
FROM UHIntermediarytbl
WHERE UnitholderID = IpUHID
-- AND AuthRejectStatus = 'A' -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
AND DefaultInterMediary <> 0
AND Introducer = 0;
--sushree CR-2252 for HSBC (hierarchy details for default UH intermediary) end

--sushree FCIS6.5 Bermuda Phase 2 FS_FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 start
tPrevEPU		UHDividendBalanceTbl_Custom.EPU%TYPE;
--sushree FCIS6.5 Bermuda Phase 2 FS_FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 end

tUHSerialNumber 	UnitHolderSerialTbl.UHSerialNumber%TYPE; -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016

/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: Start*/
PROCEDURE Dbg (p_Msg VARCHAR2) 
IS
   l_Msg VARCHAR2 (32767);
 BEGIN
   l_Msg := 'spRecalcFreezeholding_h_Custom ==>' || p_Msg;
   Debug.PR_Debug ('UT', l_Msg);
END Dbg;
/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: End*/

BEGIN
    Dbg ('Inside spRecalcFreezeholding_h_Custom');
    --sushree CR-2252 for HSBC (hierarchy details for default UH intermediary) start
    tChkDefaultInt        := NULL;
    spCmnCheckClientCtry ('DEFAULTINT',tChkDefaultInt,ipModuleID);
    --sushree CR-2252 for HSBC (hierarchy details for default UH intermediary) end

    FOR eachRec IN c_FundsForFreezeHoldings
    LOOP
		BEGIN
			SAVEPOINT SPRECALCFREEZEHND;

      Dbg ('eachRec.FundID :'||eachRec.FundID);


			Select 	a.UnitsForFreezeHoldings
			Into tUnitsForFreezeHoldings
			From IncomeDistributionRuleTbl a
			Where a.FundID = eachRec.FundID
			And a.RuleEffectiveDate = (Select RuleEffectiveDate
								From FundDemographicsTbl
								Where FundID = eachRec.FundID
								And Once_Auth = 'Y'
								and LatestRule <> 0
								)
			-- And a.AuthType = 'A' -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
			And a.CorporateActionType = eachRec.CorporateActionType;

      Dbg ('tUnitsForFreezeHoldings :'||tUnitsForFreezeHoldings);


			--Sudhakar@AFS-UAT5.10/50 on 19-Apr-2005 Start
			tUHDivUnits := 0;
			tUHBalUnits := 0;

			SELECT 	NVL(SUM(UNITBALANCE),0) 
			INTO 	tUHDivUnits
			FROM 	UHDividendBalanceTbl
			WHERE 	Fundid = eachRec.FundID
			AND 	DividendNumber = eachRec.DividendNumber;

      Dbg ('tUHDivUnits :'||tUHDivUnits);


			IF tUnitsForFreezeHoldings <> 'P' THEN
				SELECT 	NVL(SUM(UnitsIn) - SUM(UnitsOut),0) 
				INTO 	tUHBalUnits
				FROM 	UHBalledgerTbl
				WHERE 	Fundid = eachRec.FundID
				--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 Start
				--AND 	TransactionDate <= eachRec.FreezeHoldingsDate;
				AND DECODE(tUnitsForFreezeHoldings,'D',TRANSACTIONDATE,'U',DEALINGDATE,'A',ENTRYDATE,'C',TRANSACTIONDATE,'S',SettlementDate,TRANSACTIONDATE) <= eachRec.FreezeHoldingsDate;
				--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 End
			ELSE
				SELECT 	NVL(SUM(UnitsIn) - SUM(UnitsOut),0) 
				INTO 	tUHBalUnits
				FROM 	UHBalledgerTbl
				WHERE 	Fundid = eachRec.FundID
				AND 	PriceDate <= eachRec.FreezeHoldingsDate;
			END IF;
			Dbg ('tUHDivUnits'||tUHDivUnits);
			Dbg ('tUHBalUnits'||tUHBalUnits);
			
			/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: Start
			--sushree FCIS6.5 Bermuda Phase 2 FS_FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 start
			BEGIN
			SELECT NVL(EPU,0)
			INTO tPrevEPU
			FROM UHDividendBalanceTbl
			WHERE Fundid = eachRec.FundID
			AND DividendNumber = eachRec.DividendNumber
			AND RowNum = 1;
			EXCEPTION
				WHEN No_Data_Found THEN
					tPrevEPU := 0;
			END;
			Dbg ('eachRec.Earningsperunit'||eachRec.Earningsperunit);
			Dbg ('tPrevEPU'||tPrevEPU);
			--sushree FCIS6.5 Bermuda Phase 2 FS_FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 end
			*/
			BEGIN
				SELECT 	NVL (EPU,0)
				INTO 	tPrevEPU
				FROM 	UHDividendBalanceTbl_Custom
				WHERE 	FundID 			= EachRec.FundID
				AND 	DividendNumber 	= EachRec.DividendNumber
				AND 	ROWNUM 			= 1;
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
					tPrevEPU := 0;
			END;
			/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: End*/
			---Dividend EQuilisation Check For Fund----
			--Pranath@HSBC UAT/567 Changes 11-Apr-2019 Starts
			SELECT DIVIDENDEQAPPLICABLE 
				INTO tDivEQApplicable
			FROM GENERALOPERATINGRULESTBL
			WHERE FUNDID = EachRec.FundID
			AND RULEEFFECTIVEDATE = (SELECT RULEEFFECTIVEDATE
								FROM FUNDDEMOGRAPHICSTBL
								WHERE FUNDID = EachRec.FundID
								AND Once_Auth = 'Y'
								AND LatestRule <> 0
								);


      Dbg ('tPrevEPU :'||tPrevEPU);
      Dbg ('tDivEQApplicable :'||tDivEQApplicable);


			--Pranath@HSBC UAT/567 Changes 11-Apr-2019 Ends
			--sushree FCIS6.5 Bermuda Phase 2 FS_FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 start
			--IF tUHDivUnits <> tUHBalUnits THEN
			IF (tUHDivUnits <> tUHBalUnits) OR (eachRec.Earningsperunit <> tPrevEPU) THEN
			--sushree FCIS6.5 Bermuda Phase 2 FS_FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 end
			--Sudhakar@AFS-UAT5.10/50 on 19-Apr-2005 End
			--Sankha@GSUPP FCIS 6.5 PROD/5286 Changes on 31-Jul-2015 START
			
				vSerialNo := 0;
				Select TXNDASEQ.NEXTVAL Into vSerialNo From Dual;

       				Dbg ('INSERT INTO UhDividendBalanceAmdHistorytbl :');

				INSERT INTO UhDividendBalanceAmdHistorytbl(Unitholderid
															,Fundid
															,Dividendnumber
															,Extractiondate
															,Unitbalance
															,Productid
															,Averagecost
															,Corporateactiontype
															,Netunitbalance
															,Policynumber
															,SerialNo
															--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
															/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: Start
															,ACCRUALAMT
															,EPU
															,OVERRIDEFLAG
															,MAKERID
															,MAKERDATE
															*/
															,TransactionNumber
															,UHSerialNumber
															/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: End*/
															--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
															)
														SELECT Unitholderid
															,Fundid
															,Dividendnumber
															,Extractiondate
															,Unitbalance
															,Productid
															,Averagecost
															,Corporateactiontype
															,Netunitbalance
															,Policynumber
															,vSerialNo
															--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
															/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: Start
															,ACCRUALAMT
															,EPU
															,OVERRIDEFLAG
															,MAKERID
															,MAKERDATE
															*/
															,TransactionNumber
															,UHSerialNumber
															/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: End*/
															--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
														FROM UHDividendBalanceTbl
														WHERE Fundid = eachRec.FundID AND DividendNumber = eachRec.DividendNumber;

       Dbg ('INSERT INTO Uhdividendhierarchyamdhisttbl :');

				Insert Into Uhdividendhierarchyamdhisttbl(Unitholderid   	 ,
														  Fundid         	 ,
														  Unitbalance    	 ,
														  Agentcode      	 ,
														  Branchcode     	 ,
														  Accountofficer 	 ,
														  Ifa            	 ,
														  Status         	 ,
														  Dividendnumber 	 ,
														  Ratio          	 ,
														  Paymentnumber  	 ,
														  Corporateactiontype,
														  Serialno
														  ,TransactionNumber
														  )
														Select Unitholderid   	 ,
														  Fundid         	 ,
														  Unitbalance    	 ,
														  Agentcode      	 ,
														  Branchcode     	 ,
														  Accountofficer 	 ,
														  Ifa            	 ,
														  Status         	 ,
														  Dividendnumber 	 ,
														  Ratio          	 ,
														  Paymentnumber  	 ,
														  Corporateactiontype,
														  vSerialNo
														  ,TransactionNumber
														 From Uhdividendbalancehierarchytbl
														 Where Fundid = eachRec.FundID AND DividendNumber = eachRec.DividendNumber;
				/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: Start*/

       Dbg ('INSERT INTO UHDividendBalAmdHistTbl_Custom :');

				INSERT INTO UHDividendBalAmdHistTbl_Custom
				(
				 UnitHolderID
				 ,FundID
				 ,DividendNumber
				 ,ExtractionDate
				 ,ProductID
				 ,PolicyNumber
				 ,CorporateActionType
				 ,AccrualAmt
				 ,EPU
				 ,OverrideFlag
				 ,Maker_ID
				 ,Maker_DT_Stamp
				 ,SerialNo
				 --Tanmay@HSBC UAT 12.4/400 Changes 12-Nov-2019 Start
				 ,Unitbalance
				 --Tanmay@HSBC UAT 12.4/400 Changes 12-Nov-2019 End
				 ,TransactionNumber 
				)
				SELECT	UnitHolderID
						,FundID
						,DividendNumber
						,ExtractionDate
						,ProductID
						,PolicyNumber
						,CorporateActionType
						,AccrualAmt 
						,EPU
						,OverrideFlag
						,Maker_ID
						,Maker_DT_Stamp
						,vSerialNo
						--Tanmay@HSBC UAT 12.4/400 Changes 12-Nov-2019 Start
						,NVL(Unitbalance,0)
						--Tanmay@HSBC UAT 12.4/400 Changes 12-Nov-2019 End
						,TransactionNumber 
				FROM	UHDividendBalanceTbl_Custom
				WHERE	FundID 				= EachRec.FundID
				AND 	DividendNumber 		= EachRec.DividendNumber;
				/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: End*/
				IF tUnitsForFreezeHoldings <> 'P' THEN
					Dbg ('tUnitsForFreezeHoldings <> P');
					--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 Start
					--FOR eachReCalDivRec IN RecalDiv(eachRec.FundID, eachRec.FreezeHoldingsDate)
					
          Dbg ('eachRec.FundID :'||eachRec.FundID);
          Dbg ('eachRec.FreezeHoldingsDate :'||eachRec.FreezeHoldingsDate);
          Dbg ('tUnitsForFreezeHoldings :'||tUnitsForFreezeHoldings);

          
          FOR eachReCalDivRec IN RecalDiv(eachRec.FundID, eachRec.FreezeHoldingsDate,tUnitsForFreezeHoldings)
					--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 End
					LOOP

          Dbg ('Inside eachReCalDivRec :');
         
						IF CheckUH%ISOPEN THEN
							CLOSE CheckUH;
						END IF;

          Dbg ('eachRec.FundID :'||eachRec.FundID);
          Dbg ('eachReCalDivRec.UnitHolderID :'||eachReCalDivRec.UnitHolderID);
          Dbg ('eachRec.DividendNumber :'||eachRec.DividendNumber);

						OPEN CheckUH(eachRec.FundID, eachReCalDivRec.UnitHolderID, eachRec.DividendNumber);
						FETCH CheckUH INTO tunitholderid, tUHSerialNumber;

            Dbg ('tunitholderid :'||tunitholderid);
            Dbg ('tUHSerialNumber :'||tUHSerialNumber);

						IF CheckUH%NOTFOUND THEN
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 Start
							--In cases where Units would have redeemed fully after the freeze holdings,UH Dividend units should be adjusted

              Dbg ('IF CheckUH%NOTFOUND THEN :');
              Dbg ('eachReCalDivRec.units :'||eachReCalDivRec.units);
 
							IF eachReCalDivRec.units > 0 THEN
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 End
								--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
								tAccrualAmt	:=	EachRec.EarningsPerUnit * EachReCalDivRec.Units;
								--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
								INSERT INTO UHDIVIDENDBALANCETBL
								(
									UNITHOLDERID, FUNDID, DIVIDENDNUMBER,
									EXTRACTIONDATE, UNITBALANCE, PRODUCTID,
									CORPORATEACTIONTYPE, NETUNITBALANCE, POLICYNUMBER
									--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
									-- ,ACCRUALAMT, EPU, MAKERID, MAKERDATE -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
									--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
									,UHSerialNumber -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
									,TransactionNumber
								)
								VALUES
								(
									eachReCalDivRec.UnitHolderID, eachRec.FundID, eachRec.DividendNumber,
									eachRec.FreezeHoldingsDate, eachReCalDivRec.units, eachReCalDivRec.ProductID,
									eachRec.CorporateActionType, eachReCalDivRec.units, eachReCalDivRec.PolicyNumber
									--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
									-- tAccrualAmt,eachRec.Earningsperunit,'SYSTEM',SYSDATE -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
									--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
									,tUHSerialNumber -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
									,'CLEARBAL'
								);
								/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: Start*/
								INSERT INTO UHDividendBalanceTbl_Custom
								(
								 UnitHolderID
								 ,FundID
								 ,DividendNumber
								 ,UnitBalance
								 ,ProductID
								 ,PolicyNumber
								 ,CorporateActionType
								 ,AccrualAmt
								 ,EPU
								 ,Maker_ID
								 ,Maker_DT_Stamp
								 ,OverrideFlag
								 ,TransactionNumber
								)
								VALUES
								(
								 EachReCalDivRec.UnitHolderID
								 ,EachRec.FundID
								 ,EachRec.DividendNumber
								 ,EachReCalDivRec.Units 
								 ,EachReCalDivRec.ProductID
								 ,EachReCalDivRec.PolicyNumber
								 ,EachRec.CorporateActionType
								 ,tAccrualAmt
								 ,EachRec.EarningsPerUnit
								 ,'SYSTEM'
								 ,SYSDATE
								 ,'N'
								 ,'CLEARBAL'
								);
								
								/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: End*/
								IF tChkDefaultInt <> 0 THEN
									Dbg ('eachReCalDivRec.UnitHolderID ' || eachReCalDivRec.UnitHolderID);
									tAgentCode 		:= NULL;
									tBranchCode 	:= NULL;
									tAccountOfficer := NULL;
									tIFA 			:= NULL;
									FOR EachIntermediary IN c_UHIntermediaryDetails(eachReCalDivRec.UnitHolderID) 
									LOOP
										IF EachIntermediary.EntityType = 'A' THEN
											tAgentCode := EachIntermediary.EntityID;
										ELSIF EachIntermediary.EntityType = 'N' THEN
											tBranchCode := EachIntermediary.EntityID;
										ELSIF EachIntermediary.EntityType = 'O' THEN
											tAccountOfficer := EachIntermediary.EntityID;
										ELSIF EachIntermediary.EntityType = 'I' THEN
											tIFA := EachIntermediary.EntityID;
										END IF;
									END LOOP;								
									INSERT INTO UHDividendBalanceHierarchyTbl
									(
									 UnitHolderID
									 ,FundID
									 ,UnitBalance
									 ,AgentCode
									 ,BranchCode
									 ,AccountOfficer
									 ,IFA
									 ,Status
									 ,DividendNumber
									 ,Ratio
									 ,PaymentNumber
									 ,TransactionNumber
									 ,TxnCategory
									 ,CorporateActionType
									)
									VALUES
									(
									 EachReCalDivRec.UnitHolderID
									 ,EachRec.FundID
									 ,EachReCalDivRec.Units
									 ,tAgentCode
									 ,tBranchCode
									 ,tAccountOfficer
									 ,tIFA
									 ,0
									 ,EachRec.DividendNumber
									 ,1
									 ,NULL
									 ,'CLEARBAL'
									 ,'L'
									 ,EachRec.CorporateActionType
									);
								ELSE
									FOR vCurHierarchy IN CurRecalHierarchy (eachRec.FundID, eachReCalDivRec.UnitHolderID,eachRec.FreezeHoldingsDate)
									LOOP
										tUHBalanceRatio := 0;
										tUHBalanceRatio := vCurHierarchy.unitbalance /eachReCalDivRec.units;
										INSERT INTO UHDividendBalanceHierarchyTbl
										(
										 UnitHolderID
										 ,FundID
										 ,UnitBalance
										 ,AgentCode
										 ,BranchCode
										 ,AccountOfficer
										 ,IFA
										 ,Status
										 ,DividendNumber
										 ,Ratio
										 ,PaymentNumber
										 ,TransactionNumber
										 ,TxnCategory
										 ,CorporateActionType
										)
										VALUES
										(
										 vCurHierarchy.UnitHolderID,
										 vCurHierarchy.FundID,
										 vCurHierarchy.UnitBalance,
										 vCurHierarchy.AgentCode,
										 vCurHierarchy.BranchCode,
										 vCurHierarchy.AccountOfficer,
										 vCurHierarchy.IFA,
										 0,
										 eachRec.DividendNumber,
										 tUHBalanceRatio,
										 NULL,
										 'CLEARBAL',
										 'L',
										 eachRec.CorporateActionType
										);
									END LOOP;
								END IF;
							END IF;	--Sudhakar@AFS-UAT5.10/70 on 09-May-2005
						ELSE
             
             Dbg ('ELSE CheckUH%NOTFOUND THEN :');
              Dbg ('eachReCalDivRec.units :'||eachReCalDivRec.units);
              
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 Start
							--In cases where Units would have redeemed fully after the freeze holdings,UH Dividend units should be adjusted
							IF eachReCalDivRec.units > 0 THEN
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 End
								/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: Start	
								UPDATE UHDividendBalanceTbl
								SET UNITBALANCE = eachReCalDivRec.units, NETUNITBALANCE = eachReCalDivRec.units
								--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
									,EPU			=	eachRec.Earningsperunit
								--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
								WHERE Fundid = eachRec.FundID AND UnitHolderID = eachReCalDivRec.UnitHolderID
								AND DividendNumber = eachRec.DividendNumber;

								--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
								--update accrual amount only in case it is not Amended/Overridden
								tAccrualAmt	:=	eachReCalDivRec.units*eachRec.Earningsperunit;
								UPDATE	UHDividendBalanceTbl
								SET		ACCRUALAMT	=	tAccrualAmt
										,MakerID		=	pkgGlobal.UserID
										,MAKERDATE		=	SYSDATE
								WHERE	Fundid			=	eachRec.FundID AND UnitHolderID = eachReCalDivRec.UnitHolderID
								AND		DividendNumber	=	eachRec.DividendNumber
								AND		OVERRIDEFLAG	<>	'Y';
								--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
								*/
								UPDATE	UHDividendBalanceTbl
								SET 	UnitBalance		= EachReCalDivRec.Units, 
										NetUnitBalance 	= EachReCalDivRec.Units
								WHERE 	FundID 			= EachRec.FundID 
								AND 	UnitHolderID 	= EachReCalDivRec.UnitHolderID
								AND 	DividendNumber 	= EachRec.DividendNumber;

                Dbg ('UHDividendBalanceTbl update :');

								-- update accrual amount only in case it is not Amended/Overridden
								-- Updating the UnitBalance as well because the units in custom and kernel should not differ 
								--. If that is the case the BO view will fail.
								tAccrualAmt	:=	EachReCalDivRec.Units * EachRec.EarningsPerUnit;
								UPDATE	UHDividendBalanceTbl_Custom
								SET		AccrualAmt		= tAccrualAmt
										,Maker_ID		= pkgGlobal.UserID
										,Maker_DT_Stamp	= SYSDATE
										,EPU			= EachRec.EarningsPerUnit
										--Tanmay@HSBC UAT 12.4/400 Changes 12-Nov-2019 Start
										,UnitBalance		= EachReCalDivRec.Units
										--Tanmay@HSBC UAT 12.4/400 Changes 12-Nov-2019 End
								WHERE	FundID			= EachRec.FundID 
								AND 	UnitHolderID 	= EachReCalDivRec.UnitHolderID
								AND		DividendNumber	= EachRec.DividendNumber
								AND		OverrideFlag	<> 'Y';

                Dbg ('UHDividendBalanceTbl_Custom update :');


								UPDATE	UHDividendBalanceTbl_Custom
								SET		EPU				= EachRec.EarningsPerUnit
								WHERE	FundID			= EachRec.FundID 
								AND 	UnitHolderID 	= EachReCalDivRec.UnitHolderID
								AND		DividendNumber	= EachRec.DividendNumber
								AND		OverrideFlag	= 'Y';
								/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: End*/
								UPDATE	UHDividendBalanceHierarchyTbl
								SET 	UnitBalance		= EachReCalDivRec.Units
								WHERE 	FundID 			= EachRec.FundID
								AND 	UnitHolderID 	= EachReCalDivRec.UnitHolderID
								AND 	DividendNumber 	= EachRec.DividendNumber;
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 Start
							--In cases where Units would have redeemed fully after the freeze holdings,UH Dividend units should be adjusted

               Dbg ('UHDividendBalanceHierarchyTbl update :');
							
              ELSE
              
								DELETE FROM UHDividendBalanceTbl
								WHERE Fundid = eachRec.FundID
								AND UnitHolderID = eachReCalDivRec.UnitHolderID
								AND DividendNumber = eachRec.DividendNumber;

               Dbg ('UHDividendBalanceTbl Delete :');

								--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 Start
								DELETE FROM UHDividendBalanceTbl_Custom
								WHERE Fundid = eachRec.FundID
								AND UnitHolderID = eachReCalDivRec.UnitHolderID
								AND DividendNumber = eachRec.DividendNumber;
								--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 End

               Dbg ('UHDividendBalanceTbl_Custom Delete :');

							END IF;
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 End
						END IF;
						CLOSE CheckUH;
					END LOOP;

				ELSE--'P'
					Dbg ('tUnitsForFreezeHoldings = P');
					FOR eachReCalDivRec IN RecalDivPriceDate(eachRec.FundID, eachRec.FreezeHoldingsDate)
					LOOP
						IF CheckUH%ISOPEN THEN
							CLOSE CheckUH;
						END IF;

						OPEN CheckUH(eachRec.FundID, eachReCalDivRec.UnitHolderID, eachRec.DividendNumber);
						FETCH CheckUH INTO tunitholderid, tUHSerialNumber;

						IF CheckUH%NOTFOUND THEN
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 Start
							--In cases where Units would have redeemed fully after the freeze holdings,UH Dividend units should be adjusted
							--Sruthy@HSBCMINT/GLOBALTA-18311 Changes 13-Oct-2022 Starts
							BEGIN
								SELECT	UHSERIALNUMBER
								INTO	TUHSERIALNUMBER
								FROM	UNITHOLDERSERIALTBL
								WHERE	UNITHOLDERID	= EACHRECALDIVREC.UNITHOLDERID
								AND		POLICYNUMBER	= EACHRECALDIVREC.POLICYNUMBER
								AND 	PRODUCTID		= EACHRECALDIVREC.PRODUCTID;
							EXCEPTION
								WHEN NO_DATA_FOUND THEN
									DBG('in when no_data_found while getting the TUHSERIALNUMBER');
									TUHSERIALNUMBER := NULL;
								WHEN TOO_MANY_ROWS THEN
									DBG('query is returning too_many_rows');
										SELECT	MIN(UHSERIALNUMBER) 
										INTO	TUHSERIALNUMBER
										FROM	UNITHOLDERSERIALTBL
										WHERE	UNITHOLDERID	= EACHRECALDIVREC.UNITHOLDERID
										AND		POLICYNUMBER	= EACHRECALDIVREC.POLICYNUMBER
										AND 	PRODUCTID		= EACHRECALDIVREC.PRODUCTID
										GROUP BY UNITHOLDERID,POLICYNUMBER,PRODUCTID
										; 
								WHEN OTHERS THEN
									DBG('FAILED while getting the TUHSERIALNUMBER');
							END;
							--Sruthy@HSBCMINT/GLOBALTA-18311 Changes 13-Oct-2022 Ends
							
							IF eachReCalDivRec.units > 0 THEN
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 End

							--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
							tAccrualAmt	:=	EachRec.EarningsPerUnit * EachReCalDivRec.Units;
							--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end

								INSERT INTO UHDIVIDENDBALANCETBL
								(
									UNITHOLDERID, FUNDID, DIVIDENDNUMBER,
									EXTRACTIONDATE, UNITBALANCE, PRODUCTID,
									CORPORATEACTIONTYPE, NETUNITBALANCE, POLICYNUMBER
									--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
									-- ,ACCRUALAMT, EPU, MAKERID, MAKERDATE -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
									--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
									,UHSerialNumber -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
									,TransactionNumber
								)
								VALUES
								(
									eachReCalDivRec.UnitHolderID, eachRec.FundID, eachRec.DividendNumber,
									eachRec.FreezeHoldingsDate, eachReCalDivRec.units, eachReCalDivRec.ProductID,
									eachRec.CorporateActionType, eachReCalDivRec.units, eachReCalDivRec.PolicyNumber
									--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
									-- tAccrualAmt,eachRec.Earningsperunit,'SYSTEM',SYSDATE -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
									--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
									,tUHSerialNumber -- FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016
									,'CLEARBAL'
								);
								/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: Start*/
								INSERT INTO UHDividendBalanceTbl_Custom
								(
								 UnitHolderID
								 ,FundID
								 ,DividendNumber
								 ,UnitBalance
								 ,ProductID
								 ,PolicyNumber
								 ,CorporateActionType
								 ,AccrualAmt
								 ,EPU
								 ,Maker_ID
								 ,Maker_DT_Stamp
								 ,OverrideFlag
								 ,TransactionNumber
								)
								VALUES
								(
								 EachReCalDivRec.UnitHolderID
								 ,EachRec.FundID
								 ,EachRec.DividendNumber
								 ,EachReCalDivRec.Units 
								 ,EachReCalDivRec.ProductID
								 ,EachReCalDivRec.PolicyNumber
								 ,EachRec.CorporateActionType
								 ,tAccrualAmt
								 ,EachRec.EarningsPerUnit
								 ,'SYSTEM'
								 ,SYSDATE
								 ,'N'
								 ,'CLEARBAL'
								);
								/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: End*/
							END IF;	--Sudhakar@AFS-UAT5.10/70 on 09-May-2005
						ELSE
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 Start
							--In cases where Units would have redeemed fully after the freeze holdings,UH Dividend units should be adjusted
							IF eachReCalDivRec.units > 0 THEN
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 End
								UPDATE UHDividendBalanceTbl
								SET UNITBALANCE = eachReCalDivRec.units, NETUNITBALANCE = eachReCalDivRec.units
								WHERE Fundid = eachRec.FundID AND UnitHolderID = eachReCalDivRec.UnitHolderID
								AND DividendNumber = eachRec.DividendNumber;

								--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
								--update accrual amount only in case it is not Amended/Overridden
								tAccrualAmt	:=	EachReCalDivRec.Units * EachRec.EarningsPerUnit;
								/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: Start
								UPDATE	UHDividendBalanceTbl
								SET		ACCRUALAMT	=	tAccrualAmt , EPU = eachRec.Earningsperunit
								WHERE	Fundid			=	eachRec.FundID AND UnitHolderID = eachReCalDivRec.UnitHolderID
								AND		DividendNumber	=	eachRec.DividendNumber
								AND		OVERRIDEFLAG	<>	'Y';
								*/
								--Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
								-- update accrual amount only in case it is not Amended/Overridden
								tAccrualAmt	:=	EachReCalDivRec.Units * EachRec.EarningsPerUnit;
								UPDATE	UHDividendBalanceTbl_Custom
								SET		AccrualAmt		= tAccrualAmt
										,Maker_ID		= pkgGlobal.UserID
										,Maker_DT_Stamp	= SYSDATE
										,EPU			= EachRec.EarningsPerUnit
								WHERE	FundID			= EachRec.FundID 
								AND 	UnitHolderID 	= EachReCalDivRec.UnitHolderID
								AND		DividendNumber	= EachRec.DividendNumber
								AND		OverrideFlag	<> 'Y';

								UPDATE	UHDividendBalanceTbl_Custom
								SET		EPU				= EachRec.EarningsPerUnit
								WHERE	FundID			= EachRec.FundID 
								AND 	UnitHolderID 	= EachReCalDivRec.UnitHolderID
								AND		DividendNumber	= EachRec.DividendNumber
								AND		OverrideFlag	= 'Y';
								/*FCIS_12.1.0.0$HSBCHK_R2 :: J2EE upgrade :: Sathiss :: 11-Nov-2016 :: End*/
							
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 Start
							--In cases where Units would have redeemed fully after the freeze holdings,UH Dividend units should be adjusted
							ELSE
								DELETE FROM UHDividendBalanceTbl
								WHERE Fundid = eachRec.FundID
								AND UnitHolderID = eachReCalDivRec.UnitHolderID
								AND DividendNumber = eachRec.DividendNumber;
								
								--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 Start
								DELETE FROM UHDividendBalanceTbl_Custom
								WHERE Fundid = eachRec.FundID
								AND UnitHolderID = eachReCalDivRec.UnitHolderID
								AND DividendNumber = eachRec.DividendNumber;
								--Tarun@HSBC UAT 12.4/338 Changes 16-Sep-2019 End
							END IF;
							--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 End
						END IF;
						CLOSE CheckUH;
						Dbg ('Before Update hierarchy');
						Delete From Uhdividendbalancehierarchytbl
						Where Fundid = eachRec.FundID
						And Unitholderid = eachReCalDivRec.UnitHolderID
						And DividendNumber = eachRec.DividendNumber;

						--sushree CR-2252 for HSBC (hierarchy details for default UH intermediary) start
						IF tChkDefaultInt <> 0 THEN
							Dbg ('eachReCalDivRec.UnitHolderID'||eachReCalDivRec.UnitHolderID);
							tAgentCode := Null;
							tBranchCode := Null;
							tAccountOfficer := Null;
							tIFA := Null;
							For EachIntermediary in c_UHIntermediaryDetails(eachReCalDivRec.UnitHolderID) Loop
								IF EachIntermediary.EntityType = 'A' THEN
									tAgentCode := EachIntermediary.EntityID;
								ELSIF EachIntermediary.EntityType = 'N' THEN
									tBranchCode := EachIntermediary.EntityID;
								ELSIF EachIntermediary.EntityType = 'O' THEN
									tAccountOfficer := EachIntermediary.EntityID;
								ELSIF EachIntermediary.EntityType = 'I' THEN
									tIFA := EachIntermediary.EntityID;
								END IF;
							End loop;

							Insert Into Uhdividendbalancehierarchytbl(
										Unitholderid   	 ,
										Fundid         	 ,
										Unitbalance    	 ,
										Agentcode      	 ,
										Branchcode     	 ,
										Accountofficer 	 ,
										Ifa            	 ,
										Status         	 ,
										Dividendnumber 	 ,
										Ratio          	 ,
										Paymentnumber  	 ,
										Corporateactiontype
										,TransactionNumber
										)
									Values(	eachReCalDivRec.UnitHolderID,
										eachRec.FundID,
										eachReCalDivRec.units,
										tAgentCode,
										tBranchCode,
										tAccountOfficer,
										tIFA,
										0,
										eachRec.DividendNumber,
										1,
										Null,
										eachRec.CorporateActionType
										,'CLEARBAL'
										);
						ELSE
						--sushree CR-2252 for HSBC (hierarchy details for default UH intermediary) end
							For vCurHierarchy In CurRecalHierarchy(eachRec.FundID, eachReCalDivRec.UnitHolderID,eachRec.FreezeHoldingsDate)
							Loop
								tUHBalanceRatio := 0;
								tUHBalanceRatio := vCurHierarchy.unitbalance /eachReCalDivRec.units;

								Insert Into Uhdividendbalancehierarchytbl(
										  Unitholderid   	 ,
										  Fundid         	 ,
										  Unitbalance    	 ,
										  Agentcode      	 ,
										  Branchcode     	 ,
										  Accountofficer 	 ,
										  Ifa            	 ,
										  Status         	 ,
										  Dividendnumber 	 ,
										  Ratio          	 ,
										  Paymentnumber  	 ,
										  Corporateactiontype
										  ,TransactionNumber
										  )
								 Values(vCurHierarchy.unitholderid	,
										vCurHierarchy.fundid	  	,
										vCurHierarchy.unitbalance	,
										vCurHierarchy.Agentcode		,
										vCurHierarchy.Branchcode	,
										vCurHierarchy.Accountofficer,
										vCurHierarchy.IFA			,
										0							,
										eachRec.DividendNumber		,
										tUHBalanceRatio				,
										Null						,
										eachRec.CorporateActionType
										,'CLEARBAL'
										);
							End Loop;
						--sushree CR-2252 for HSBC (hierarchy details for default UH intermediary) start
						END IF;
						--sushree CR-2252 for HSBC (hierarchy details for default UH intermediary) end
					END LOOP;

				END IF;--tUnitsForFreezeHoldings

				--Pranath@HSBC UAT/567 Changes 11-Apr-2019 Starts
				DBG('tUnitsForFreezeHoldings--->'||tUnitsForFreezeHoldings);
				DBG('eachRec.ProcessedType--->'||eachRec.ProcessedType);
				DBG('tDivEQApplicable------>'||tDivEQApplicable);
				DBG('eachRec.FundID-------->'||eachRec.FundID);
				DBG('eachRec.DividendNumber----->'||eachRec.DividendNumber);	
				DBG('eachRec.CorporateActionType'||eachRec.CorporateActionType);	
				l_HisDone	:= 'Y';
				IF tUnitsForFreezeHoldings IS NOT NULL  AND (tUnitsForFreezeHoldings NOT IN ( 'D','U','A') AND tDivEQApplicable = 1) 
					OR ( NVL(eachRec.ProcessedType,'*') = 'Z') OR (tUnitsForFreezeHoldings = 'S') THEN
					
					DBG('These Part Of History Insertion will be handled in Custom Code --PKGDIVIDENDFUCNTION_H_CUSTOM');
				
				ELSE 
					DBG('GOING TO HISTORY TBL INSERT AND DELETE UHDIVIDENDBALANCETBL EXSISTING RECORD');
					IF  eachRec.FundID IS NOT NULL AND eachRec.DividendNumber IS NOT NULL THEN					
						DBG('Going To Call pkgDividendJob_h_Custom.SfInsUHDivbalamdHst_Custom');
						IF NOT pkgDividendJob_h_Custom.SfInsUHDivbalamdHst_Custom(eachRec.FundID,eachRec.DividendNumber,eachRec.CorporateActionType) THEN	
							DBG('Failed In  Call for Custom SfInsUHDivbalamdHST');
							l_HisDone := 'N';
						END IF;
					END IF;
				END IF;
				IF l_HisDone <> 'N' THEN
					DBG('Going to call spFreezeHoldings--->');
					pkgDividendFunctions.spFreezeHoldings
					(
					ipModuleID,
					ipKeyString,
					eachRec.FundID,
					eachRec.DividendNumber,
					eachRec.CorporateActionType,
					'Y'
					);
				END IF;	--Sankha@GSUPP FCIS 6.5 PROD/5286 Changes on 31-Jul-2015 END		
				COMMIT;							
			END IF;	--Sudhakar@AFS-UAT5.10/50 on 19-Apr-2005
			--Pranath@HSBC UAT/567 Changes 11-Apr-2019 Ends
		EXCEPTION
			WHEN OTHERS THEN
				Dbg ('General Error = ' || SUBSTR(SQLERRM, 1, 150));
				ROLLBACK TO SPRECALCFREEZEHND;
				spInsertResultTbl('E-INSERT', ' UHDividendBalanceTbl ', SUBSTR(SQLERRM, 1, 150), 'SPReCalcFreezeHoldings',ipkeystring,20054);
				COMMIT;
				RETURN;
		END;
    END LOOP;
	--Sudhakar@AFS-UAT5.10/70 on 09-May-2005 Start
    --RETURN;
    spInsertResultTbl('I-SUCCESS', ' UHDividendBalanceTbl ', 'RecalcFreezeHoldings Completed', 'SPReCalcFreezeHoldings',ipkeystring,20054);
	COMMIT;
    --Sudhakar@AFS-UAT5.10/70 on 09-May-2005 End
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        spErrorCode:='E-SQLERR';
        spErrorMsg:=SubStr(SQLERRM,1,255);
        spErrorNum:=20054 ;
        spErrorProc:= 'SPReCalcFreezeHoldings';
        spInsertResultTbl (spErrorCode,'','When Others Error' || spErrorMsg,spErrorProc,ipKeystring, spErrorNum);
        COMMIT;
    RETURN;
END spRecalcFreezeholding_h_Custom;
/
