CREATE OR REPLACE PROCEDURE spGetFundsforDivProcess_Custom(ipKeyString  In Varchar2,
                                                           ipAppDate    In Varchar2,
                                                           ipDateFormat In Varchar2,
                                                           ipModuleID   In Varchar2) Is

  /*******************************************************************************************
  **
  **  This source is part of the Oracle FLEXCUBE Investor Services Software System
  **  and is copyrighted by Oracle Financial Services Software Limited.
  **  All rights reserved.  No part of this work may be reproduced,
  **  stored in a retrieval system, adopted or transmitted in any form or
  **  by any means, electronic, mechanical, photographic, graphic,
  **  optic recording or otherwise, translated in any language or
  **  computer language, without the prior written permission of
  **  Oracle Financial Services Software Limited.
  **
  **  Oracle Financial Services Software Limited.
  **  10-11, SDF I, SEEPZ, Andheri (East),
  **  MUMBAI - 400 096.
  **  INDIA
  **
  **  Copyright © 1995 - 2018 by
  **  Oracle Financial Services Software Limited.
  **
  **  Created By          		:
  **  Creation Date       		:   26/09/2002
  **  Purpose             		:
  **  Changed By          		:   Chitra R
  **  Changed Date        		:   19/12/2002
  **  Purpose             		:   FCIS 5.2 DEKA-II release changes start
	
  **  Changed By      			:   Lakshmi Narayana L.
  **  Changed Date        		:   23-Sep-2004
  **  Purpose         			:   AFS Retro Changes for AFS-UAT5.5/264
  **  Changed By          		:   Girish.D
  **  Changed Date        		:   07/Oct/2005
  **  Purpose             		:   FCIS6.1 ITR1 SCF#104
  **  Changed By          		:   Balki
  **  Changed Date        		:   02/Nov/2005
  **  Purpose             		:   FCIS6.2 RBTT problem - Doesn't work for FirstDividendDeclareDate
  **  Changed By          		:   Hanuman Prasad
  **  Changed Date        		:   19-Dec-2006
  **  Purpose             		:   Afs Retro-Fcis6.5, for AFS-LIVE5.10/227
  **  Changed By          		:   Krishna Pathak
  **  Changed Date        		:   February 24,2007
  **  Purpose             		:   FCIS 6.5 ITR2 SCF#70
  **  Last Modified By          : Leela R
  **  Last Modified On          : 24/Feb/2010
  **  Last Modified Reason      : ITR1 SFR1 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0)
  **  Last Modified By          : Leela R
  **  Last Modified On          : 06/Apr/2010
  **  Last Modified Reason      : ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0)
  **  Last Modified By          : Leela R
  **  Last Modified On          : 16/Apr/2010
  **  Last Modified Reason      : ITR1 SFR20 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0)
  **  Last Modified By          : Pooja Yadav M S
  **  Last Modified On          : 14/Mar/2018
  **  Last Modified Reason      : FCIS_12.4.0.0.0$HSBCHK_R6 :: POOJA :: CORPORATE ACTIONS
  
  **********************************************************************************************/
  gappdate     				date := to_date(ipappdate, ipdateformat);
  texist       				number;
  tFetchedDate 				int := 0;

  tEffectivePayFromDate  	Date;
  tEffectivePayFromDate1 	Date;
  tEffectivePayFromDate2 	Date;
  tEffectivePayToDate    	Date;
  tDate                  	Date;
  --Suman>>
  tPaytillDate 				Date;
  --Suman<<
----SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI Start
p_EqApplicable  GeneralOperatingRulesTbl.Dividendeqapplicable%type := 0;
--SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI End

  --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) Start
  tlastday 					Date;
  tlastday1					Date;
  --Start FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR1 SFR#18
  tprocessdate 				Date := TO_DATE('01/01/1900', 'DD/MM/YYYY');
  --End FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR1 SFR#18

  tempdate                  Date;
  processpmtlastbusinessday varchar2(2);
  l_count                   number;
  opHoliday                 number;
  opPrevWorkDate            Date;
  opNextWorkDate            Date;
  t_date                    Date;
  --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) End

  --Leela R on 06/Apr/2010 ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
  tmmffund Generaloperatingrulestbl.mmffund%TYPE;
  --Leela R on 06/Apr/2010 ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
  --Leela R on 06/Apr/2010 ITR1 SFR20 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
  --leela_sfx--t_count          Number:=0;
  --Leela R on 06/Apr/2010 ITR1 SFR20 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
  /* Declare variables for error handling */
  /* Declare variables for error handling */
  terrorCode   spresulttbl.errorcode%type;
  terrornumber spresulttbl.errornumber%type;
  ttablename   spresulttbl.tablename%type;
  tdesc        spresulttbl.description%type;
  tprocname    spresulttbl.procedurename%type;
  --Balki - RBTT - 18/Dec/2005 -Start
  tFound boolean;
  --Balki - RBTT - 18/Dec/2005 -End
  --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 Start
  TDIVIDENDTYPE  FUNDDIVIDENDDECLARETBL.DIVIDENDTYPE%TYPE; 
  --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 End

  /* Declare exceptions */
  no_funds_for_processing_error exception;
  view_created_success_message 	exception;
  Invalid_input_params_message 	exception;
  no_data_in_defaultsTbl 		exception;
  spGetDateForHolidayRuleErr 	exception;

  
  /* Cursor for Regular Dividends*/
  CURSOR c_RegularDividend is
    SELECT a.Fundid,
           a.CORPORATEACTIONTYPE,
           a.DividendPaymentFreq,
           a.DividendDeclareFreq,
           b.FundStartDate,
           b.FiscalStartYear,
           b.FiscalEndYear,
           a.HolidayRule,
           a.FirstDividendDeclareDate,
           a.LastPaymentNumber
           --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) Start
          ,
           --a.PROCESSPYMTASOFLSTBUSSDAY,
           --a.PROCESSINGLAG
			(Select PROCESSPYMTASOFLSTBUSSDAY
			  From INCOMEDISTRIRULETBL_CUSTOM c
			 Where a.FUNDID = c.fundid
			   and c.RULEEFFECTIVEDATE = a.ruleeffectivedate
			   and c.CORPORATEACTIONTYPE = a.CORPORATEACTIONTYPE) PROCESSPYMTASOFLSTBUSSDAY,
		   (Select PROCESSINGLAG
			  From INCOMEDISTRIRULETBL_CUSTOM c
			 Where a.FUNDID = c.fundid
			   and c.RULEEFFECTIVEDATE = a.ruleeffectivedate
			   and c.CORPORATEACTIONTYPE = a.CORPORATEACTIONTYPE) PROCESSINGLAG
    --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) End
      FROM IncomeDistributionRuleTbl a, FundDemographicsTbl b
     WHERE a.fundid = b.fundid
       and a.ruleeffectivedate = b.ruleeffectivedate
      -- and upper(a.authtype) = 'A'  	--Sujith J2EE Upgrade
       --and a.authtype = b.authtype	--Sujith J2EE Upgrade
       and b.latestrule <> 0
       And
          --START Prasanna/Prakash 14-Aug-2002. STR2 SCF#1 Flex@-FCIS Integration
           b.FundEnabled <> 0
		   --END Prasanna/Prakash 14-Aug-2002. STR2 SCF#1 Flex@-FCIS Integration
	   --FCIS_12.4.0.0.0$HSBCHK_R6 :: POOJA :: CORPORATE ACTIONS:: 31-JAN-2017 :: STARTS		
       and (
            EXISTS(Select 1
            from FundCalendarInfoTbl b
            Where b.FundId = a.FundId
            And FundHoliday =  0)
			OR  EXISTS ( 
						SELECT 	1
						FROM 	FundCalendarInfoTbl
						WHERE 	FundID 		= a.FundID
						AND 	FundHoliday =  1 
						AND 	(
								 SELECT FunctionApplicable 
								 FROM 	ClientCtryTbl 
								 WHERE 	FunctionCode = 'DIVPAYPROCONHOL' 
								 ) <> 0
						)		   
			)
		--FCIS_14.5.0.0.0$HSBCMINT_Sprint(7.5) :: Mohit Rawat :: GLOBALTA-18062 :: 10-OCT-2022 :: STARTS
		AND ((PKGGLOBAL.GtaEnabled = 0) 
			OR (NVL(pkgGlobal.SegmentID,'FMG') ='FMG')
					OR PKGGLOBAL.GtaEnabled = 1 
					AND ( EXISTS (SELECT 1
											FROM FundPreferenceHdrTbl FPFH
										WHERE FPFH.Once_Auth ='Y' 
										AND FPFH.FUNDID = A.FUNDID
											AND FPFH.Record_Stat='O' 
											AND NVL(FPFH.SegmentID,'FMG') = PKGGLOBAL.SegmentID
									) )	
			);
		--FCIS_14.5.0.0.0$HSBCMINT_Sprint(7.5) :: Mohit Rawat :: GLOBALTA-18062 :: 10-OCT-2022 :: ENDS
			--FCIS_12.4.0.0.0$HSBCHK_R6 :: POOJA :: CORPORATE ACTIONS:: 31-JAN-2017 :: ENDS						
  --and a.FundiD = 'DIVFD1' and CorporateActiontype = 'C';

  /* Cursor for Interim Dividends*/
  CURSOR c_InterimFund is
  --Leela R on 06/Apr/2010 ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
  /*Regular Dividends upon amendment will be reversed and Interim dividends are generated equivalent to regular dividends.
    Only amended dividends should be selected for the payment process.
    Instead of appdate max of dividendtodate and min of dividendtodate should be selectd to avoid
    picking of current month dividends for MMF funds while processing amendents for previous months*/
  --SELECT distinct fundid, CorporateActionType from FundDividendDeclareTbl a
    SELECT fundid,
           CorporateActionType,
		   --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 Start
		   SIGN(EARNINGSPERUNIT) EPUTYPE,
		   --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 End
           max(dividendtodate) dividendtodate,
           min(dividendfromdate) dividendfromdate
      from FundDividendDeclareTbl a
    --Leela R on 06/Apr/2010 ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
     WHERE dividendstatus = 5
       and upper(Dividendtype) = 'I'
       and
          --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 Start
		  --nvl(Decode(CORPORATEACTIONTYPE, 'C', EarningsPerUnit,STOCKDIVIDENDPARENTRATIO),0) <> 0 AND
		  (NVL(DECODE(CORPORATEACTIONTYPE, 'C', EARNINGSPERUNIT,STOCKDIVIDENDPARENTRATIO),0) <> 0 OR PROCESSEDTYPE = 'Z' OR PROCESSEDTYPE = 'R') AND 
		  --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 End
           (gappdate - DividendDeclareDate) >= 0
       and
          -- Chitra FCIS 5.2 DEKA-II release changes
      --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI
       --   upper(processedtype) IN ('N', 'R')
           upper(processedtype) IN ('N', 'R','Z')
       --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI
       and upper(a.AUTH_STAT) = 'A' --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI --Updated the column alias
	   --FCIS_12.4.0.0.0$HSBCHK_R6 :: POOJA :: CORPORATE ACTIONS:: 31-JAN-2017 :: STARTS
       And (
			EXISTS (
					SELECT 	1
					FROM 	FundCalendarInfoTbl
					WHERE 	FundID 		= a.FundID
					AND 	FundHoliday =  0
				  )
			OR  EXISTS ( 
						SELECT 	1
						FROM 	FundCalendarInfoTbl
						WHERE 	FundId 		= a.FundId
						AND 	FundHoliday =  1 
						AND 	(
								 SELECT FunctionApplicable 
								 FROM 	ClientCtryTbl 
								 WHERE 	FunctionCode = 'DIVPAYPROCONHOL' 
								 ) <> 0
					   )
			)
		--FCIS_14.5.0.0.0$HSBCMINT_Sprint(7.5) :: Mohit Rawat :: GLOBALTA-18062 :: 10-OCT-2022 :: STARTS
		AND ((PKGGLOBAL.GtaEnabled = 0) 
			OR (NVL(pkgGlobal.SegmentID,'FMG') ='FMG')
					OR PKGGLOBAL.GtaEnabled = 1 
					AND ( EXISTS (SELECT 1 
											FROM FundPreferenceHdrTbl FPFH
										WHERE FPFH.Once_Auth ='Y' 
										AND FPFH.FUNDID = A.FUNDID
											AND FPFH.Record_Stat='O' 
											AND NVL(FPFH.SegmentID,'FMG') = PKGGLOBAL.SegmentID
									) )	
			)
		--FCIS_14.5.0.0.0$HSBCMINT_Sprint(7.5) :: Mohit Rawat :: GLOBALTA-18062 :: 10-OCT-2022 :: ENDS
		--FCIS_12.4.0.0.0$HSBCHK_R6 :: POOJA :: CORPORATE ACTIONS:: 31-JAN-2017 :: ENDS						

    --Leela R on 06/Apr/2010 ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
	 --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 Start
     --group by a.fundid, a.CorporateActionType;
	 group by a.fundid, a.CorporateActionType, SIGN(EARNINGSPERUNIT);
	 --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 End
  --Leela R on 06/Apr/2010 ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
  --and a.FundiD = 'DIVFD1' and CorporateActiontype = 'C'

  Cursor c_DividendPaidTillDate(FundId_In FundDividendPaymentTbl.FundID%Type, CorporateActionType_In FundDividendPaymentTbl.CorporateActionType%Type) Is
  --START Prasanna FCIS5.5 ITR1 17-Mar-2004 SCF#174 9NT202
  /***Select DividendPaidTillDate
      From FundDividendPaymentTbl
      Where FundID = FundId_In
      And CorporateActionType = CorporateActionType_In
      And PaymentNumber In
      (
          Select Max(PaymentNumber) From FundDividendPaymentTbl
          Where FundID = FundId_In And CorporateActionType = CorporateActionType_In
          -- Chitra FCIS 5.2 DEKA-II ITR1 SCF#20 Start
          and OldPaymentNumber is NULL
          -- Chitra FCIS 5.2 DEKA-II ITR1 SCF#20 End
      );****/
    Select DividendPaidTillDate
      From FundDividendPaymentTbl
     Where FundID = FundId_In
       And CorporateActionType = CorporateActionType_In
       And PaymentNumber In
           (Select Max(a.PaymentNumber)
              From FundDividendPaymentTbl a, FundDividendDeclareTbl b
             Where a.FundID = FundId_In
               And a.CorporateActionType = CorporateActionType_In
               And b.FundID = a.FundID
               And b.CorporateActionType = a.CorporateActionType
               And b.PaymentNumber = a.PaymentNumber
               And b.DividendType = 'R'
                  -- Chitra FCIS 5.2 DEKA-II ITR1 SCF#20 Start
               and a.OldPaymentNumber is NULL
            -- Chitra FCIS 5.2 DEKA-II ITR1 SCF#20 End
            );
  --END Prasanna FCIS5.5 ITR1 17-Mar-2004 SCF#174 9NT202
	PROCEDURE DBG(P_MSG VARCHAR2)  IS
		L_MSG     VARCHAR2(32767);
	BEGIN
		L_MSG := 'spGetFundsforDivProcess_Custom ==>'||P_MSG;
		DEBUG.PR_DEBUG('UT' ,L_MSG);
END DBG;
  FUNCTION sfFindEndOfPeriod(pStartDate      DATE,
                             pDivDecFreq     IncomeDistributionRuleTbl.DividendDeclareFreq%Type,
                             pDivDecFreqType varChar2) RETURN DATE AS
    pEndOFPeriod DATE;
  BEGIN
    If (pDivDecFreqType) = 'F' Then
      If (pDivDecFreq) = 'D' Then
        --duration is  1 day
        pEndOFPeriod := pStartDate + 1;
      ElsIf (pDivDecFreq) = 'W' Then
        --duration is  1 week
        pEndOFPeriod := pStartDate + 7;
      ElsIf (pDivDecFreq) = 'F' Then
        --duration is  1 fortnight
        pEndOFPeriod := pStartDate + 15;
      ElsIf (pDivDecFreq) = 'M' Then
        --duration is  1 month
        pEndOFPeriod := add_months(pStartDate, 1);
      ElsIf (pDivDecFreq) = 'Q' Then
        --duration is  1 quarter
        pEndOFPeriod := add_months(pStartDate, 3);
      ElsIf (pDivDecFreq) = 'H' Then
        --duration is  half a year
        pEndOFPeriod := add_months(pStartDate, 6);
      ElsIf (pDivDecFreq) = 'Y' Then
        --duration is  1 year
        pEndOFPeriod := add_months(pStartDate, 12);
      End If;
      --Beginning of the next period - 1 is the end of the current period
      pEndOFPeriod := pEndOFPeriod - 1;
    ElsIf (pDivDecFreqType) = 'B' Then
      If (pDivDecFreq) = 'D' Then
        --duration is  1 day
        pEndOFPeriod := pStartDate - 1;
      ElsIf (pDivDecFreq) = 'W' Then
        --duration is  1 week
        pEndOFPeriod := pStartDate - 7;
      ElsIf (pDivDecFreq) = 'F' Then
        --duration is  1 fortnight
        pEndOFPeriod := pStartDate - 15;
      ElsIf (pDivDecFreq) = 'M' Then
        --duration is  1 month
        pEndOFPeriod := add_months(pStartDate, -1);
      ElsIf (pDivDecFreq) = 'Q' Then
        --duration is  1 quarter
        pEndOFPeriod := add_months(pStartDate, -3);
      ElsIf (pDivDecFreq) = 'H' Then
        --duration is  half a year
        pEndOFPeriod := add_months(pStartDate, -6);
      ElsIf (pDivDecFreq) = 'Y' Then
        --duration is  1 year
        pEndOFPeriod := add_months(pStartDate, -12);
      End If;
      --Beginning of the next period - 1 is the end of the current period
      --pEndOFPeriod := pEndOFPeriod - 1;
      pEndOFPeriod := pEndOFPeriod; --Girish Doubt
    End If;
    RETURN pEndOFPeriod;
  EXCEPTION
    WHEN OTHERS THEN
      DBG('In others exception of sfFindEndOfPeriod');
  END sfFindEndOfPeriod;

Begin
  --DBG('Skipping the Kernel is done in the extensibilty package');
  --pkgDividendFunctions.Pr_Set_Skip_Kernel;	
  DBG('Starting the proc spGetFundsforDivProcess_Custom');	
  If ipKeyString Is Null Or ipAppDate Is Null Or ipDateFormat Is Null Then
	DBG('Invalid_input_params_message Error!..');
    Raise Invalid_input_params_message;
  End If;

  Delete From FundsForDivProcessTbl;
  Commit;

  For EachFund In c_RegularDividend Loop
    --Lakshmi Narayana, AFS Retro changes on 23-Sep-2004, Sudhakar@AFS-UAT5.5/264 on 20-Jul-2004 Start
    BEGIN	
      --Lakshmi Narayana, AFS Retro changes on 23-Sep-2004, Sudhakar@AFS-UAT5.5/264 on 20-Jul-2004 End
      --Idea is to start from fiscal year and loop for payment frequency till application date
      -- in case of Payment is Fiscal year based.
      -- if first div declare date is Null then fiscal start is Payment from date.
      --Get the EffectivePayToDate.
      --Subtract the frequency to get tEffectivePayFromDate2.
      --Get LastPayDate + 1 into tEffectivePayFromDate1.
      --EffectivePayFromDate will be the Max of tEffectivePayFromDate1 and tEffectivePayFromDate2
	  DBG('Starting the c_RegularDividend Cursor');
      DBG('Delete from FundDiv' || EachFund.FundId || '~' ||EachFund.LastPaymentNumber || '~' ||EachFund.CorporateActionType);
    
      --Leela R on 24/Feb/2010 ITR1 SFR1 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
      tlastday := NULL;
      --Leela R on 24/Feb/2010 ITR1 SFR1 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
    
      Delete from FundDividendPaymenttbl
       Where FundID = EachFund.FundId
         And PaymentNumber > EachFund.LastPaymentNumber
         And
            -- Rakesh/Praveen UAT/4864 - Start
            -- CorporateActionType = EachFund.CorporateActionType;
             CorporateActionType = EachFund.CorporateActionType
         AND NOT EXISTS (SELECT 1
                FROM ComputeDividendTempTbl
               WHERE FUNDID = EachFund.FundId
                 AND ProcessedType = 'Y');
      -- Rakesh/Praveen UAT/4864 - End
    
      tFetchedDate := 0;
      For EachRec In c_DividendPaidTillDate(EachFund.FundId,EachFund.CorporateActionType) Loop
        tFetchedDate           := 1;
        tEffectivePayFromDate1 := EachRec.DividendPaidTillDate;
        tEffectivePayFromDate1 := tEffectivePayFromDate1 + 1; --To Get Next Pay From Date
      End Loop;
    
      DBG('tEffectivePayFromDate1 ' ||tEffectivePayFromDate1);
      DBG('tFetchedDate' || tFetchedDate);
    
      -- Praveen UAT/5041 - Start
      -- If tFetchedDate = 0 Then
      If tFetchedDate = 0 OR tEffectivePayFromDate1 IS NULL Then
        -- Praveen UAT/5041 - End
        DBG('EachFund.FundId  ' || EachFund.FundId);
        DBG('EachFund.FundId  ' || EachFund.CorporateActionType);
        Select Min(DividendFromDate)
          Into tEffectivePayFromDate1
          From FundDividendDeclareTbl
         Where FundID = EachFund.FundId
           And CorporateActionType = EachFund.CorporateActionType
           And DividendType = 'R'
              --Vinod/Prakash - Start - SQA Sampling Fix - 25/09/2002
              --To get EffectivePayFromDate which equals the min(divfromdate) of the dividend falling in same payment cycle.
              --Skipped records are not considered for deriving the EffectivePayFromDate.
           And ProcessedType <> 'S'
              --Vinod/Prakash - End
           And Auth_stat = 'A'
           And PaymentNumber In
               (Select Max(PaymentNumber)
                  From FundDividendDeclareTbl
                 Where FundID = EachFund.FundId
                   And CorporateActionType = EachFund.CorporateActionType
                   And DividendType = 'R'
                   And Auth_stat = 'A')
         Group by FundID;
      
      End If;
    
      DBG('tEffectivePayFromDate1 2: ' ||tEffectivePayFromDate1);
    
      If EachFund.FirstDividendDeclareDate Is Not Null Then
        DBG('FirstDivDeclareDate Is Not Null');
        --If FirstDivDeclareDate Is Not Null Then Get HighValueDate Into FiscalEnd
        If pkgCmnData.sfGetDefaultsIndex(ipModuleID) Then
          EachFund.FiscalEndYear   := pkgCmnData.pkgDefaultsTbl(pkgCmnData.pkgDefaultsIndex).HighDateValue;
          EachFund.FiscalStartYear := tEffectivePayFromDate1;
        Else
          Raise no_data_in_defaultsTbl;
        End If;
      End If;
      --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) Start
      --Vazeem@HSBC FCIS6.5 UAT/2634 Start
      --IF /*Nvl(EachFund.processlag,0) = 0 OR*/  NVL(EachFund.PROCESSPYMTASOFLSTBUSSDAY,'N') <> 'Y' then
      IF EachFund.DividendPaymentFreq = 'D' OR NVL(EachFund.PROCESSPYMTASOFLSTBUSSDAY, 'N') <> 'Y' then
        --Vazeem@HSBC FCIS6.5 UAT/2634 End
        --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) End
      
        --Start From FiscalStart and loop for payment frequency till application date.
        --Balki - FCIS 6.2 - Got this error in RBTT - Does't work for FirstDividendDeclareDate - Start
        --tEffectivePayToDate := EachFund.FiscalStartYear;
        tEffectivePayToDate := EachFund.FiscalStartYear - 1;
        --Balki - FCIS 6.2 - End
        tDate := EachFund.FiscalStartYear;
        While tDate <= gappdate Loop
          tDate := sfFindEndOfPeriod(tDate,EachFund.DividendPaymentFreq,'F');
          If tDate > gappdate Then
            --Suman Kumar * FCIS 6.1 (RBTT Div) Changes * 23-Sep-2005 >>
            /*Incase of MMF(payment frequency as Monthly), if dividend pay From and To date is 1-jan-2005 to 31-jan-2005 and holiday is declared in
            the system from 29-jan-2005 to 1-feb-2005 then system should process the divided till 31st jan on 28th jan 2005(If Holiday rule is set as-Prior).
            */
            --Girish/Balki FCIS6.1 ITR1 SCF#104 on 27/Sep/2005 Start
            IF sfFmgIsHoliday(to_char(tDate, 'dd/mm/yyyy'),EachFund.FundId,'F') Then
              terrorCode := '';
              tdesc      := '';
              spFmgGetPrevWorkDate(tDate,
                                   1,
                                   tPaytillDate,
                                   terrorCode,
                                   tdesc,
                                   ipModuleID,
                                   EachFund.FundID,
                                   'F');
              If terrorCode <> 'I-SUCCESS' Then
				DBG('Raising the Holiday Rule Error ~1..');
                raise spGetDateForHolidayRuleErr;
              End If;
            
              If tPaytillDate = gappdate Then
                tEffectivePayToDate := tDate;
              End If;
            End If;
            --Girish/Balki FCIS6.1 ITR1 SCF#104 on 27/Sep/2005 End
            --Suman Kumar * FCIS 6.1 (RBTT Div) Changes * 23-Sep-2005 <<
            Exit;
          Else
            tEffectivePayToDate := tDate;
            tDate               := tDate + 1;
          End If;
        End Loop;
      
        --Subtract the frequency to get tEffectivePayFromDate2.
        tEffectivePayFromDate2 := sfFindEndOfPeriod(tEffectivePayToDate,EachFund.DividendPaymentFreq,'B');
      
        --EffectivePayFromDate will be the Max of tEffectivePayFromDate1 and tEffectivePayFromDate2
        If tEffectivePayFromDate1 > tEffectivePayFromDate2 Then
          tEffectivePayFromDate := tEffectivePayFromDate1;
        Else
          tEffectivePayFromDate := tEffectivePayFromDate2;
        End If;
      
        --Swamy FCIS6.5 22-mar-2010  (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) Start
        --Leela R on 21/Apr/2010 ITR2 SFRX For Bermuda Phase2 Enhancements(FC_v.IS_6.5.0.0.HSBCHK.4.0) start
      ELSE
        tlastday              := LAST_DAY(tEffectivePayFromDate1);
        tEffectivePayFromDate := tEffectivePayFromDate1;
        tEffectivePayToDate   := gappdate + 1;
      
        DBG('FundID-->' || EachFund.Fundid ||'-FUND DIV FREQ' || EachFund.DividendPaymentFreq);
        DBG('tEffectivePayFromDate ' || tEffectivePayFromDate);
        DBG('tEffectivePayFromDate1 ' || tEffectivePayFromDate1);
        DBG('tEffectivePayToDate ' || tEffectivePayToDate);
        DBG('tlastday b4 ' || tlastday);
      
        tprocessdate := gappdate; --TO_DATE('01/01/1900','DD/MM/YYYY');
      
        LOOP
          DBG(' tlastday  DATE b4   ' || tlastday ||'##EachFund.DividendPaymentFreq--' ||EachFund.DividendPaymentFreq);        
          IF EachFund.DividendPaymentFreq in ('M') AND
             tprocessdate <> gappdate then          
            tlastday := sfFindEndOfPeriod(tlastday,EachFund.DividendPaymentFreq,'F');          
          ELSIF EachFund.DividendPaymentFreq in ('Q', 'H') then          
            tDate   := EachFund.FiscalStartYear;
            l_count := 1;
            DBG('fiscal start date is --> ' || tDate);
          
            while tDate < gappdate Loop
              if l_count = 1 then
                t_date := last_day(add_months(tdate, -1));
                tDate  := sfFindEndOfPeriod(tDate,EachFund.DividendPaymentFreq,'F');
              else
                tDate := last_day(sfFindEndOfPeriod(tDate,EachFund.DividendPaymentFreq,'F'));
              end if;
              l_count := l_count + 1;
              DBG('Last day of ' || l_count ||'quarter is --> ' || tDate);
            end loop;
            tlastday := tDate;
          
          ELSIF EachFund.DividendPaymentFreq in ('Y') AND
           tprocessdate <> gappdate then          
            tlastday := sfFindEndOfPeriod(tlastday,EachFund.DividendPaymentFreq,'F');          
          END IF;        
          DBG(' tlastday  DATE AFTR   ' || tlastday ||'##EachFund.DividendPaymentFreq--' ||EachFund.DividendPaymentFreq);        
          tlastday := LAST_DAY(tlastday);        
          tlastday1 := tlastday; --Jaison R3 IUT1#39
          DBG(' tlastday1 ' || tlastday1 ||'##EachFund.PROCESSINGLAG--' ||EachFund.PROCESSINGLAG);
          terrorCode := '';
          tdesc      := '';
          --Vazeem@HSBC FCIS6.5 UAT/2634 Start
          --Logid should be, last business day of month - processing Lag, if this falls on a holiday, then get the previous working day
          /*spFMGGetCalendarDetails(tlastday ,EachFund.PROCESSINGLAG,EachFund.PROCESSINGLAG,ipModuleID,opHoliday,opPrevWorkDate,opNextWorkDate,terrorCode,
                            tdesc,EachFund.FundId,'F');   --- changed ip entity id to fund id and flag to "F"
          
            IF terrorCode <> 'I-SUCCESS' THEN
              raise spGetDateForHolidayRuleErr;
            END IF;
          */
          If sfFMGIsHoliday(to_char(tlastday1, 'dd/mm/yyyy'),EachFund.FundId,'F') Then
            spFmgGetPrevWorkDate(tlastday1,
                                 1,
                                 tlastday1,
                                 terrorCode,
                                 tdesc,
                                 ipModuleID,
                                 EachFund.FundID,
                                 'F');
          End If;
        
          tprocessdate := tlastday1 - NVL(EachFund.PROCESSINGLAG, 0);
        
          If sfFMGIsHoliday(to_char(tprocessdate, 'dd/mm/yyyy'),EachFund.FundId,'F') Then
            --IF EachFund.HolidayRule = 'P' THEN
            --Start FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR1 SFR#20
            --IF opHoliday <> 0 THEN
            --spFmgGetPrevWorkDate(opPrevWorkDate, 1, opPrevWorkDate, terrorCode, tdesc,ipModuleID,EachFund.FundID,'F');
            -- IF terrorCode <> 'I-SUCCESS' THEN
            --   raise spGetDateForHolidayRuleErr;
            -- END IF;
            --END IF;
            --End FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR1 SFR#20
            --tprocessdate := opPrevWorkDate;
            --ELSE
            --spfmggetnextworkdate(opPrevWorkDate, 1, tprocessdate, terrorCode, tdesc,ipModuleID,EachFund.FundID,'F');
            --IF terrorCode <> 'I-SUCCESS' THEN
            -- raise spGetDateForHolidayRuleErr;
            --END IF;
            --END IF;
            spFmgGetPrevWorkDate(tprocessdate,
                                 1,
                                 tprocessdate,
                                 terrorCode,
                                 tdesc,
                                 ipModuleID,
                                 EachFund.FundID,
                                 'F');
          END IF;
          --Vazeem@HSBC FCIS6.5 UAT/2634 End
        
          DBG(' PROCESSING  DATE    ' || tprocessdate);
          DBG(' APPLICATION   DATE    ' || gappdate);
        
          --Vazeem@HSBC FCIS6.5 UAT/2634 Start
          --IF (tprocessdate) = gappdate THEN
		  --FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: IUT Issue 35 Starts
		  --commenting the check (tprocessdate) <= gappdate
		  --Otherwise when tprocessdate > gappdate, tEffectivePayToDate will remain gappdate+1 and dividend will be processed for MMF Funds even if it is not month-end
          --IF (tprocessdate) <= gappdate THEN
		  --FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: IUT Issue 35 Ends
            --Vazeem@HSBC FCIS6.5 UAT/2634 End
            --Vazeem@HSBC FCIS6.5 UAT/2886 Start
            If NVL(EachFund.PROCESSPYMTASOFLSTBUSSDAY, 'N') = 'Y' and
               NVL(EachFund.PROCESSINGLAG, 0) > 0 THEN
              tEffectivePayToDate := tlastday1 - NVL(EachFund.PROCESSINGLAG, 0);
            ELSE
              --Vazeem@HSBC FCIS6.5 UAT/2886 End
              tEffectivePayToDate := tprocessdate;
            END IF; --Vazeem@HSBC FCIS6.5 UAT/2886
		  --FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: IUT Issue 35 Starts
          --END IF;
		  --FCIS_12.4.0.0.0$HSBCHK_R10.2 - Keerthi :: T+0 dividend :: IUT Issue 35 Ends
        
          exit when((tprocessdate >= gappdate) or EachFund.DividendPaymentFreq in ('Q', 'H'));
        
        END LOOP;
        --End FLEXCUBE V.IS 6.5.0.0.HSBCK.4.0 ITR1 SFR#18
      
      END IF;
      --Leela R on 21/Apr/2010 ITR2 SFRX For Bermuda Phase2 Enhancements(FC_v.IS_6.5.0.0.HSBCHK.4.0) end
      --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) End
    
      --Check For Holiday
      --Suman Kumar * FCIS 6.1 (RBTT Div) Changes * 23-Sep-2005 >>
      /*Incase of MMF(payment frequency as Monthly), if dividend pay
      From and To date is 1-jan-2005 to 31-jan-2005 and holiday is declared in
      the system from 29-jan-2005 to 1-feb-2005 then system should process the
      divided till 31st jan on 28th jan 2005(If Holiday rule is set as-Prior).
      */
    
      DBG('-----spGetDateForHolidayRule----------:' || tEffectivePayToDate || '~' || EachFund.HolidayRule || '~' || tPaytillDate);
      --spGetDateForHolidayRule(tEffectivePayToDate,EachFund.HolidayRule,1,1,tEffectivePayToDate,terrorCode ,tdesc ,terrornumber,ipModuleID,EachFund.FundId,'F');
      --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) Start
      --Vazeem@HSBC FCIS6.5 UAT/2886 Start Commented Bermuda specific enhancement
      --IF   NVL(EachFund.PROCESSPYMTASOFLSTBUSSDAY,'N') <> 'Y' then
      --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) End
      spGetDateForHolidayRule(tEffectivePayToDate,
                              EachFund.HolidayRule,
                              1,
                              1,
                              tPaytillDate,
                              terrorCode,
                              tdesc,
                              terrornumber,
                              ipModuleID,
                              EachFund.FundId,
                              'F');
      --Suman Kumar * FCIS 6.1 (RBTT Div) Changes * 23-Sep-2005<<
      --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) Start
      --ELSE
      --tPaytillDate := tEffectivePayToDate;
      --END IF;
      --Swamy FCIS6.5 22-mar-2010 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) End
    
      DBG('-----terrorCode:----------:' || terrorCode);
      If terrorCode <> 'I-SUCCESS' Then
        raise spGetDateForHolidayRuleErr;
      End If;
      --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI Start 
                BEGIN
                    Select  NVL(Dividendeqapplicable,0)
                    INTO  p_EqApplicable
                    From  FundDemographicsTbl A
                            ,Generaloperatingrulestbl B
                    Where A.FUNDID        = EachFund.FundId
                    And   A.Auth_Stat      = 'A'
                    And   A.FundId        = B.FundId
                    And   A.RULEEFFECTIVEDATE   = B.RULEEFFECTIVEDATE
                    --And   A.authtype      = B.authtype
                    And     A.Latestrule <> 0
                    ;       
                EXCEPTION
                    WHEN OTHERS THEN
                        p_EqApplicable := 0;
                end;
       --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI End
      DBG('-----5 No error:----------:' || terrorCode || tPaytillDate || 'gappdate' || gappdate);
      begin
        SELECT 1
          into texist
          FROM FundDividendDeclareTbl
         WHERE (DividendStatus >= 0 and
               --Prasad@Afs Retro-Fcis6.5,19-Dec-2006,Start
               --Prathish@AFS-LIVE5.10/227 - 06-Sep-2005 - Start
               --consider only the regular dividends...
               DividendType = 'R' and
               --Prathish@AFS-LIVE5.10/227 - 06-Sep-2005 - End
               --Prasad@Afs Retro-Fcis6.5,19-Dec-2006,End
               --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI Start
            --   nvl(Decode(ProcessedType,'S',1,Decode(CORPORATEACTIONTYPE, 'C', EarningsPerUnit,STOCKDIVIDENDPARENTRATIO)),0) <> 0 AND
             nvl(Decode(ProcessedType,'S',1,Decode(CORPORATEACTIONTYPE, 'C', DECODE(p_EqApplicable, 0, EarningsPerUnit, 1),STOCKDIVIDENDPARENTRATIO)),0) <> 0 AND
           --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI End                        
               --Suman Kumar * FCIS 6.1 (RBTT Div) Changes * 23-Sep-2005>>
               --(gappdate - tEffectivePayToDate) >= 0 and
               (gappdate - tPaytillDate) >= 0 and
               --Suman Kumar * FCIS 6.1 (RBTT Div) Changes * 23-Sep-2005<<
               upper(processedtype) <> 'Y' and upper(Auth_Stat) = 'A' and
               CorporateActionType = EachFund.CorporateActionType and
               --Prakash@FCIS6.4 - Internal - 08/09/2006 - Start
               upper(Dividendtype) = 'R' and
               --Prakash@FCIS6.4 - Internal - 08/09/2006 - End
               Fundid = EachFund.FundId)
           and rownum < 2;
        DBG('After SQL1');
      
        if SQL%FOUND then
          begin
            --Balki - RBTT - 18/Dec/2005 -Start
            tFound := false;
            for eachrec in (select *
                              from FundDividendDeclareTbl
                            --Krishna FCIS 6.5 ITR2 SCF#70 February 24,2007 Start
                            --Where ((ProcessedType = 'S' AND DividendStatus < 9 ) OR (ProcessedType <> 'S' AND DividendStatus = 5 )) AND
                            --nvl(Decode(ProcessedType,'S',1,Decode(CORPORATEACTIONTYPE, 'C', EarningsPerUnit,STOCKDIVIDENDPARENTRATIO)),0) <> 0 AND
                            --upper(processedtype) <> 'Y' and
                             Where PROCESSEDTYPE IN ('N','Z')--SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI
                               AND DividendStatus = 5 AND 
                              --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI Start                            
                            --   AND Decode(CORPORATEACTIONTYPE, 'C', NVL(EarningsPerUnit,0),NVL(STOCKDIVIDENDPARENTRATIO,0)) <> 0 AND
                              Decode(CORPORATEACTIONTYPE, 'C', DECODE(p_EqApplicable, 0, NVL(EarningsPerUnit,0), 1),NVL(STOCKDIVIDENDPARENTRATIO,0)) <> 0 AND
                               --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI END
                                  --Krishna FCIS 6.5 ITR2 SCF#70 February 24,2007 End
                                   upper(AUTH_STAT) = 'A'
                               and Fundid = EachFund.FundId
                               and CorporateActionType =
                                   EachFund.CorporateActionType
                               and
                                  --Prakash@FCIS6.4 - Internal - 08/09/2006 - Start
                                   upper(Dividendtype) = 'R'
                               and
                                  --Prakash@FCIS6.4 - Internal - 08/09/2006 - End
                                   (ExchangeRateDateforDividend is null or
                                   ExchangeRateDateforDividend <= gappdate)) loop
              tDate := eachrec.dividenddeclaredate;
              DBG('gappdate' || gappdate || 'tDate' || tDate);
              If sfFmgIsHoliday(to_char(tDate, 'dd/mm/yyyy'),EachFund.FundId,'F') Then
                terrorCode := '';
                tdesc      := '';
                spFmgGetPrevWorkDate(tDate,
                                     1,
                                     tDate,
                                     terrorCode,
                                     tdesc,
                                     ipModuleID,
                                     EachFund.FundID,
                                     'F');
                If terrorCode <> 'I-SUCCESS' Then
                  raise spGetDateForHolidayRuleErr;
                End If;
              End If;
            
              DBG('gappdate' || gappdate || 'tDate' || tDate);
            
              if (gappdate - tDate) >= 0 then
                DBG('here it has come');
                tFound := true;
                exit when(gappdate - tDate) >= 0;
              end if;
            end loop;
            /*SELECT distinct 1 into texist from FundDividendDeclareTbl
            Where ((ProcessedType = 'S' AND DividendStatus < 9 ) OR (ProcessedType <> 'S' AND DividendStatus = 5 )) AND
            nvl(Decode(ProcessedType,'S',1,Decode(CORPORATEACTIONTYPE, 'C', EarningsPerUnit,STOCKDIVIDENDPARENTRATIO)),0) <> 0 AND
            (gappdate - dividenddeclaredate) >= 0 and
            upper(processedtype) <> 'Y' and
            upper(authtype) = 'A' and
            Fundid = EachFund.FundId and
            CorporateActionType = EachFund.CorporateActionType and
            (ExchangeRateDateforDividend is null or ExchangeRateDateforDividend <= gappdate);*/
            --Balki - RBTT - 18/Dec/2005 -End
          
            DBG('After SQL2');
          
            --Balki - RBTT - 18/Dec/2005 -Start
            --if SQL%found then
            --Swamy FCIS6.5 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) Start
            /*   if tFound then  */
            if tFound and tEffectivePayFromDate <= tEffectivePayToDate then
              --Swamy FCIS6.5 (Dividend Process Changes for Bermuda Phase -2) FC v IS6.5.0.0.HSBCHK.4.0) End
              --Balki - RBTT - 18/Dec/2005 -End
              Insert Into FundsForDivProcessTbl
                (FundId,
                 CorporateActionType,
                 EffectivePayFromDate,
                 EffectivePayToDate,
				 DIVIDENDTYPE)
              Values
                (EachFund.FundId,
                 EachFund.CorporateActionType,
                 tEffectivePayFromDate,
                 tEffectivePayToDate,
				 'R');
              DBG('here ' || EachFund.FundId);
              DBG(tEffectivePayFromDate);
              DBG(tEffectivePayToDate);
            End If;
          exception
            when NO_DATA_FOUND then
              DBG('NO_FUND FOR PROCESSING - 1');
          end;
        end if;
      exception
        when NO_DATA_FOUND then
          DBG('Proceeding to Next Record');
      end;
      --Lakshmi Narayana, AFS Retro changes on 23-Sep-2004, Sudhakar@AFS-UAT5.5/264 on 20-Jul-2004 Start
    EXCEPTION
      WHEN OTHERS THEN
        DBG(SQLERRM);
        NULL;
        DBG('Proceeding Next Record');
    END;
    --Lakshmi Narayana, AFS Retro changes on 23-Sep-2004, Sudhakar@AFS-UAT5.5/264 on 20-Jul-2004 End
  End Loop;

  /* In case of Interim Dividends, there is no need to check for the payment frequencies*/
  DBG('b4 interim' || gappdate);
  For EachIntFund In c_InterimFund Loop
    begin
      DBG('EachIntFund.FundId' || EachIntFund.FundId);
      DBG('EachIntFund.CorporateActionType' ||  EachIntFund.CorporateActionType);
      --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI Start - Moved from below and included Equalisation Applicable
        BEGIN
            Select  NVL(mmffund,0)
                    ,NVL(B.DIVIDENDEQAPPLICABLE,0)
            INTO  tmmffund
                    ,p_EqApplicable
            From  FundDemographicsTbl A
                    ,Generaloperatingrulestbl B
            Where A.FUNDID        = EachIntFund.FundId
            And   A.AUTH_STAT      = 'A'
            And   A.FundId        = B.FundId
            And   A.RULEEFFECTIVEDATE   = B.RULEEFFECTIVEDATE
            --And   A.authtype      = B.authtype
            And     A.Latestrule <> 0
            ;       
        EXCEPTION
            WHEN OTHERS THEN
                tmmffund := 0;
                p_EqApplicable := 0;
        end;
        --SANDHYA MUPPARAJU FCIS_12.4.0.0.0$HSBCHK_R9 - 15-feb-2019 REAL TIME EQUI End
      select distinct 1
        into texist
        from FundDividendDeclareTbl
       WHERE DividendStatus = 5
         --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 Start
		 --and nvl(Decode(CORPORATEACTIONTYPE, 'C', EarningsPerUnit,STOCKDIVIDENDPARENTRATIO),0) <> 0 AND
		 AND (nvl(Decode(CORPORATEACTIONTYPE, 'C', DECODE(p_EqApplicable, 0, EarningsPerUnit, 1),STOCKDIVIDENDPARENTRATIO),0) <> 0 OR PROCESSEDTYPE = 'Z' OR PROCESSEDTYPE = 'R') AND
		 --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 End
             (gappdate - dividenddeclaredate) >= 0
         and
            -- Chitra FCIS 5.2 DEKA-II release changes
             --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 Start
			 --upper(processedtype) IN ('N', 'R')
			 UPPER(PROCESSEDTYPE) IN ('N','R','Z')
			 --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 End
         and upper(AUTH_STAT) = 'A'
         and Fundid = EachIntFund.FundId
         and CorporateActionType = EachIntFund.CorporateActionType
         and
            --Prakash@FCIS6.4 - Internal - 08/09/2006 - Start
             upper(Dividendtype) = 'I'
         and
            --Prakash@FCIS6.4 - Internal - 08/09/2006 - End
             (ExchangeRateDateforDividend is null or
             ExchangeRateDateforDividend <= gappdate);
    
      DBG('texist' || texist);
    
      --Leela R on 06/Apr/2010 ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start     
      Select  NVL(mmffund,0)
      INTO  tmmffund
      From  FundDemographicsTbl A,Generaloperatingrulestbl B
      Where A.FUNDID        = EachIntFund.FundId
      And   A.Auth_Stat        = 'A'
      And   A.FundId        = B.FundId
      And   A.RULEEFFECTIVEDATE   = B.RULEEFFECTIVEDATE
    --  And   A.authtype        = B.authtype
      And     A.Latestrule <> 0;                 
      --Leela R on 06/Apr/2010 ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
      if SQL%found then
        DBG('b4 insert for interim-->' || EachIntFund.FundId);
		--Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 Start
		TDIVIDENDTYPE := 'I';
		IF EACHINTFUND.EPUTYPE = -1 THEN
			TDIVIDENDTYPE := 'N';
		ELSIF EACHINTFUND.EPUTYPE = 0 THEN
			TDIVIDENDTYPE := 'Z';
		END IF;
		--Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 End
			
        --Leela R on 06/Apr/2010 ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
        /*For Regular dividends upon amendment will generate Interim dividends.
              For MMF funds only amended dividends should be selected for the payment process.
        Instead of appdate max of dividendtodate and min of dividendtodate should be select to avoid
        picking of current month dividends while processing amendents for previous months*/
        --insert into FUNDSFORDIVPROCESSTBL values(EachIntFund.FundId, EachIntFund.CorporateActionType, gappdate, gappdate);
        Insert Into FUNDSFORDIVPROCESSTBL
        values
          (EachIntFund.FundId,
           EachIntFund.CorporateActionType,
           Decode(tmmffund, 0, gappdate, EachIntFund.DividendFromDate),
           Decode(tmmffund, 0, gappdate, EachIntFund.DividendToDate),
		   --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 Start
		   --'I');
		   TDIVIDENDTYPE,
		   --FCIS_14.4.0.0.0$HSBCUKTA_R18 :: 14.4-Kernel-Patchset-14.4.0.1.0 :: Aditi Sisodia :: 03-Nov-2020 :: Start
		   PKGGLOBAL.SEGMENTID
		   --FCIS_14.4.0.0.0$HSBCUKTA_R18 :: 14.4-Kernel-Patchset-14.4.0.1.0 :: Aditi Sisodia :: 03-Nov-2020 :: End
		   );
		   --Tarun@HSBC UAT 12.4/269 Changes 25-Jul-2019 End
        --Leela R on 06/Apr/2010 ITR1 SFR17 For Bermuda Phase2 Enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
        DBG('after insert for interim');
      end if;
    exception
      when NO_DATA_FOUND then
        DBG('No Data Found');
    end;
  End Loop;

  SELECT count(*) into texist from FUNDSFORDIVPROCESSTBL;

  DBG('texist' || texist);

  if texist = 0 then
    DBG('no_FUND FOR PROCESSING - 2');
    raise no_funds_for_processing_error;
  else
    raise view_created_success_message;
  end if;

exception
  when no_funds_for_processing_error then
    terrorCode   := 'I-WARNING';
    terrornumber := 20060;
    ttablename   := ' ';
    tprocname    := 'spGetFundsforDivProcess_Custom';
    tdesc        := 'No Funds available for Dividend Processing';
    spInsertResultTbl(terrorCode,
                      ttablename,
                      tdesc,
                      tprocname,
                      ipkeystring,
                      terrornumber);
    commit;
  when Invalid_input_params_message then
    terrorCode   := 'I-ERROR';
    terrornumber := 20118;
    ttablename   := ' ';
    tprocname    := 'spGetFundsforDivProcess_Custom';
    tdesc        := 'Input parameters cannot be null';
    spInsertResultTbl(terrorCode,
                      ttablename,
                      tdesc,
                      tprocname,
                      ipkeystring,
                      terrornumber);
    commit;
  when view_created_success_message then
    DBG('Here committed');
    terrorCode   := 'I-SUCCESS';
    terrornumber := 20056;
    ttablename   := ' ';
    tprocname    := 'spGetFundsforDivProcess_Custom';
    tdesc        := 'Fetching of funds successful';
    spInsertResultTbl(terrorCode,
                      ttablename,
                      tdesc,
                      tprocname,
                      ipkeystring,
                      terrornumber);
    commit;
  when spGetDateForHolidayRuleErr then
    terrorCode   := 'I-ERROR';
    terrornumber := 20131;
    ttablename   := ' ';
    tdesc        := 'Call to Function spGetDateForHolidayRule failed';
    tprocname    := 'spGetFundsforDivProcess_Custom';
    spInsertResultTbl(terrorCode,
                      ttablename,
                      tdesc,
                      tprocname,
                      ipkeystring,
                      terrornumber);
    commit;
  when no_data_in_defaultsTbl then
    terrorCode   := 'I-WARNING';
    terrornumber := 20130;
    ttablename   := ' ';
    tprocname    := 'spGetFundsforDivProcess_Custom';
    tdesc        := 'No data in DefaultsTbl for FPKey=ipModuleID'; --Prakash - Modified To Incorporate TAMF Changes - 29/11/2001
    spInsertResultTbl(terrorCode,
                      ttablename,
                      tdesc,
                      tprocname,
                      ipkeystring,
                      terrornumber);
    commit;
  when others then
    terrorCode   := 'E-SQLERR';
    terrornumber := 20058;
    ttablename   := ' ';
    tprocname    := 'spGetFundsforDivProcess_Custom';
    tdesc        := SQLERRM;
    spInsertResultTbl(terrorCode,
                      ttablename,
                      tdesc,
                      tprocname,
                      ipkeystring,
                      terrornumber);
    commit;
end spGetFundsforDivProcess_Custom;
/