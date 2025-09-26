CREATE OR REPLACE Procedure spGetLoadOvrdTempInfo_h_custom
(
/*------------------------------------------------------------------------------------------
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright © 1995 - 2015  Oracle and/or its affiliates.  All rights reserved.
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
** Created By			: Girish.D
** Written Date			: 28/Jan/2004
** Purpose				: FCIS 5.5 ,AFS/29, Load override enhancements, 28/Jan/2004.
				  			This procedure populates a temp table LoadOverrideInfoTempTbl, with the overidable main
				  			and derived load.

** Change Log			:1
** Changed By			:A.Prasanna Kumar
** Change Date			:26-Aug-2004
** Change Reason		:FCIS5.7 9NT224 ABSA Benchmarking Changes

** Change Log			:2
** Changed By			:Pranesh N. Vandali
** Change Date			:21-Oct-2004
** Change Reason		:FCIS 5.9 ITR1 SCF#18

** Last Modified By : Neeraja
** Last modified on : 27-Jan-2011
** Reason           : FCIS 9.2 Extensbility Changes

** Last Modified By : Ganesh.A
** Last modified on : 28-Feb-2011
** Reason           : 9NT1440-FCIS 9.2-Kernel-SFR#11817832

** Last Modified By : Ganesh.A
** Last modified on : 29-Feb-2011
** Reason           : 9NT1440-FCIS 9.2-Kernel-SFR#11926702

** Last Modified By : S. ChandraMohan
** Last modified on : 11-Sep-2013
** Reason           : 9NT1588 - FCIS 12.0.1_SUPPORT - SFR#17408246 - CNSL - OASIS

** Last Modified By : GayathriL
** Last modified on : 24-Aug-2013
** Reason           : 9NT1588 - FCIS 12.0.1_SUPPORT - SFR#17358664

** Last Modified By : Nitesh Chaturvedi
** Last modified on : 19-Feb-2013
** Reason           : The loads which we are populating in the Transaction load override section must be in
                    : the table TxnLoadsTempTbl. Hence in the cursor query to fetch the loads mapped to a fund added a exists
					: clause for the TxnLoadsTempTbl.
** Search String    : 9NT1588 - FCIS 12.0.1_SUPPORT - SFR#17421238

** Last Modified By : Siva
** Last modified on : 09-Jan-2014
** Reason           : 18021312 - SWITCH-IN LOAD OVERRIDE DETAILS NOT AVAILABLE.
** Search String    : 18021312 - SWITCH-IN LOAD OVERRIDE DETAILS NOT AVAILABLE.

** Last Modified By : Lavanya M
** Last modified on : 07-Mar-204
** Reason           : 18349948  - The Normal Switch when Enrich was giving Error for populating the Switch in Details
** Search String    : PID-FCIS_12.0.3_PLAN01_ITR1_SFR_18349948

**Changed By         : Gayathri.L
**Changed on         : 14-May-2014
**Change Description : RDR / LEGACY search string <9NT1588 - FCIS_12.0.2.0.0 - RDR Enhancements / LEGACY Changes>
                       1) 9NT1588 :: FCIS 12.0.2 -  RDR CHANGES
                       2) 9NT1588 :: FCIS 12.0.2 -  LEGACY CHANGES
                       3) 9NT1588 :: FCIS 12.0.2 - ITR#1 SFR#17037759
                       4) 9NT1588 - FCIS 12.0.2 - ITR1 - SFR#17164482
**Search String      : 1) FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban
                       2) FCIS_12.0.4 - RDR Retro changes <Legacy change> - Nandhakumar Vemban
                       3) FCIS_12.0.4 - RDR Retro < ITR1 - SFR 17037759 > - Saravanan.C
                       4) FCIS_12.0.4 - RDR Retro < ITR1 - SFR 17164482 > - S.ChandraMohan

**  Changed By        : Lavanya M
**  Changed On        : 11-JUL-2014
**  Changed Reason 	  : The Dilution Levy load population after project allocation.
**  Search String     : FCIS_12.0.4_IUT-Dilutionlevy-SFR#14

**  Changed By        : Ganesh.A
**  Changed On        : 30-JUL-2014
**  Changed Reason 	  : PNTFLX02002-FCIS12.0.4_MAT_ISSUE_19321388
**  Search String     : PNTFLX02002-FCIS12.0.4_MAT_ISSUE_19321388


**  Changed By        : Sajosh K.P
**  Changed On        : 19-AUG-2014
**  Changed Reason 	  : Load not defaulting according to the TxnCategory
**  Search String     : FCIS12.0.4_SFR#19420343

** Last Modified By : ARSHEYA S
** Last modified on : 22-DEC-2014
** Reason           : Rule Effective Date is not initialized
** Search String    : 9NT1588_FCIS 12.0.4_SUPP_ C#20261339 B#18422641

** Last Modified By : Uma Bharathi M
** Last modified on : 09-JAN-2015
** Reason           : If Product is not UT then different query needs to be used.
** Search String    : 9NT1588_FCIS 12.0.4_SUPP_C#20322367B#18525596

**  Last Modified By         : Devis Thomas
**  Last Modified On         : 03-Apr-2015
**  Last Modified Reason     : Commission and charge override for SWIFT orders. FDD_3.39  Commission Override for Swift Orders
**  Search String            : FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override

** Last Modified By         : Devis Thomas
** Last Modified On         : 17-Jun-2015
** Last Modified Reason     : If same load with different fromentity type- toentity type combination is mapped to a fund 
						      then only once the load is considered
** Search string	    	: FCIS_12.1.0_IQA_SFR_21260323

** Changed By         : Devis Thomas
** Changed On         : 23-Jul-2015
** Change Description : to entity and from entity extracted for pseudo switch
** Search Sting       : FCIS_12.1.0_ITR1_SFRNUM_21415366

** Changed By         : Joseph Raju Kurien
** Changed On         : 04-May-2016
** Change Description : HSBC J2EE upgrade

**  Changed by				: Manosangeetha M
**  Change On				: 25-JAN-2019
**  Change Description		: Modified spDailyFactorUpload as part of IUT fix for issue No : 75 in FCIS_12.4.0.0.0$HSBCHK_R9 
**  Search Sting			: FCIS_12.4.0.0.0$HSBCHK_R9 :: IUT Issue : Issu No :75

*******************************************************************************************/
 ipKeyString	     	spResultTbl.Keystring%Type
,ipFundOrGroupID		fundLoadTbl.FundID%Type
,ipType					Varchar2
,ipToFundID				fundLoadTbl.FundID%Type
,ipRuleEffectiveDate	fundLoadTbl.RuleEffectiveDate%Type
,ipTransactionType		fundLoadTbl.TransactionType%Type
,ipRefType				fundLoadTbl.RefType%Type
,ipProcessingFreq		fundLoadTbl.ProcessingFreq%Type
,opErrorCode		OUT	spResultTbl.ErrorCode%Type
,opErrorNumber		OUT	spResultTbl.ErrorNumber%Type
,opErrorDescription	OUT	spResultTbl.Description%Type
,ipCommitFlag			varchar2 :=null
--START Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 26-Aug-2004
--Changed By Amit 23/05/2005 Start
--,ipUseTable				BOOLEAN:=TRUE
,ipUseTbl				VARCHAR2	:='TRUE'
--Changed By Amit 23/05/2005 Start
--END Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 26-Aug-2004
)

AS
iploadRefType loadreftypetbl.loadreftype%type:='';  --FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban
ipTxnCategory consolidatedtxntbl.TxnCategory%type;  --FCIS12.0.4_SFR#19420343
--Changed By Amit 23/05/2005 Start
ipUseTable				BOOLEAN;
--Changed By Amit 23/05/2005 End
tLoadID 		DerivedLoadTbl.LoadID%Type;
tParentLoadID 		DerivedLoadTbl.ParentLoadID%Type;
tLoadDes 		DerivedLoadTbl.Description%Type;
tAmtOrPer 		LoadTbl.amountorpercentage%Type;
tLoadPercent		DerivedLoadTbl.LoadPercentage%Type;
tLoadException	    	EXCEPTION;

tcount			integer;
--9NT1440 Changes For projectedreturnvalue Starts
tprojectedreturnvalue  loadoverrideinfotemptbl.projectedreturnvalue%Type;
tTxnValue   Number := 0;
tCount1   Number := 0;
--9NT1440 Changes For projectedreturnvalue Ends

--Gothandaraman Starts Changes on 01-06-2005 For FCIS 6.0 - .Net Porting Related Changes
--Dervied Load Details are not getting Fetched in Transaction Load Override details
--pkUseTable		boolean:=ipUseTable;
pkUseTable		boolean;
--Gothandaraman Ends Changes on 01-06-2005 For FCIS 6.0 - .Net Porting Related Changes
l_fromentity  fundloadtbl.fromentitytype%TYPE;
l_toentity    fundloadtbl.toentitytype%TYPE;
--Ganesh changes starts--
g_SwitchToFBC           FundDemographicsTbl.FundBaseCurrency%Type;
t_amount_applied     consolidatedtxntbl.amountapplied%TYPE;
t_units_applied  consolidatedtxntbl.unitsapplied%TYPE;
tSourceCode                 sourcetbl.SOURCEID%TYPE;
tnumExchangeRate            ExchangeRateTbl.BuyRate%TYPE;
tnumEuroEquivalent          NUMBER;
tstrRateType                VARCHAR2(1);
tstrBuySRCSerialNo          ExchangeRateTbl.SerialNumber%TYPE;
tstrSellSRCSerialNo         ExchangeRateTbl.SerialNumber%TYPE;
tstrDerivedSRCSerialNo      ExchangeRateTbl.SerialNumber%TYPE;
opProcedureName  SPRESULTTBL.Procedurename%TYPE;

tDeclaredNAV            fundpricehdrtbl.declarednav%Type;
tUnitBalance            unitholderfundtbl.unitbalance%type;
--Ganesh changes Ends--

--Joseph for HSBC upgrade start
--Sushree::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
ipUnitholderID			UnitholderTbl.UnitholderID%Type;	
ipTxnIntermediary		VARCHAR2(500);
ipAmountApplied			Consolidatedtxntbl.AmountApplied%Type;
--Sushree::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
ttobinserted	boolean;
tModuleID       MODULEPROFILETBL.MODULEID%TYPE;
tTOBApplicable  clientctrytbl.functioncode%Type := 2;
tTOBID			TOBMAINTENANCEHDRTBL_CUSTOM.TOBID%Type;
toldtobid		TOBMAINTENANCEHDRTBL_CUSTOM.TOBID%Type;
tTOBException	EXCEPTION;
--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
-----FCIS_12.4.0.0.0$HSBCHK_R10.3 :: UOB SEGMENT CHANGE R10.3 ::Arkadeep :: 19-SEP-2019 :: STARTS
vAFSSPECIFIC    clientctrytbl.FUNCTIONAPPLICABLE%TYPE;
-----FCIS_12.4.0.0.0$HSBCHK_R10.3 :: UOB SEGMENT CHANGE R10.3 ::Arkadeep :: 19-SEP-2019 :: ends
--Sushree::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
tCIFNumber				UnitholderTbl.CIFNumber%Type;
tUHDeal         		pkgTransactionDal.UnitholderDealTblTyp;
blnUHDealMaintained     Boolean := False;
pkgError                SpResultTbl%ROWTYPE;
BaseReturnValue         Number := 0;
Tempidx                 Number := 0;
tUHAuthRejectStatus     UnitholderTbl.Auth_stat%TYPE;
tAgentCode				MODULEPROFILETBL.AGENTCODE%TYPE;
tBranchCode				MODULEPROFILETBL.BRANCHCODE%TYPE;
tTxnIntermediary		VARCHAR2(500);
ttotalreturnvalue		Loaddetailstbl.ReturnValue%Type;
tslabseqno				Loaddetailstbl.slabseqno%Type;
tmaximuminitialcharge	Fundcustominfotbl_custom.MAXIMUMINITIALCHARGE%Type;
treturnvalue			Loaddetailstbl.ReturnValue%Type;
tMinSlabAmount			Tobmaintenancedettbl_custom.SlabFromAmount%Type;
tAMCID					FundDemographicsTbl.AMCID%Type;
--Sushree::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
--Joseph for HSBC upgrade end

---Pranath HSBC UAT/640 16-JUL-2019 Starts
tIFDScheck				ParamsTbl.Paramvalue%Type;
tSubFundID				FundDemographicsTbl.FUNDID%Type;
---Pranath HSBC UAT/640 16-JUL-2019 Ends
---Pranath @HSBC\UAT Testing Post R11 Starts
tInterMedCount  Number := 0;
---Pranath @HSBC\UAT Testing Post R11 Ends
--FCIS_14.4.0.0.0$HSBCMINT :: GLOBALTA-17772 :: Manish Agrawal :: 02-Nov-2022 :: Starts
pkBSHKSPECIFIC		Clientctryamctbl_custom.FunctionApplicable%Type;	
tSwitchOutFbc		FundDemographicsTbl.FundBaseCurrency%Type;						
--FCIS_14.4.0.0.0$HSBCMINT :: GLOBALTA-17772 :: Manish Agrawal :: 02-Nov-2022 :: Ends

cursor c_Load_Fund(pFundID	fundLoadTbl.FundID%Type,pTransactionType	fundLoadTbl.TransactionType%Type
		   , pRefType 	fundLoadTbl.RefType%Type)
is
Select  Distinct a.LoadID,a.FundID,a.GroupID,a.ApplyRetValOn,c.LoadDescription,c.AmountOrPercentage, c.LoadCalcMethod
	  --FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override starts
    --FCIS_12.1.0_IQA_SFR_21260323 starts
	   /*,a.fromentitytype fromentitytype
	   ,a.toentitytype toentitytype*/
     --FCIS_12.1.0_IQA_SFR_21260323 ends
    --FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override ends
	--Pranath UAT/640 RETRO WITH KERNEL  12-JUL-2019 STARTS
	,A.TRANSACTIONTYPE , A.REFTYPE
	--Pranath UAT/640 RETRO WITH KERNEL 12-JUL-2019 ENDS 
	from  FundLoadTbl a , LoadTbl c
	--Pranesh-24/8/2004-AOS Bencmarking start
	--Where clause is rearraged according to
	where  a.FundID = pFundID
	and a.RuleEffectiveDate = (Select MAX(b.RuleEffectivedate)
								--Pranesh-21/10/2004-SCF#18-FCIS5.9ITR1-start
								--Selecting the Max ruleeffective is wrong. If the previous ruleeffective date has the
								--load and the latest rule doesn't have the load then also in transaction the load
								--override details will appear. Hence selecting the Max Ruleeffective date from FundDemographicstbl.
				   				--from FundLoadTbl b
				   				from FundDemographicsTbl b
				   				--Pranesh-21/10/2004-SCF#18-FCIS5.9ITR1-end
				   				Where b.FundID=pFundID
				   				and b.RuleEffectiveDate <= ipRuleEffectiveDate
				   				--And  b.AUTH_STAT='A'
                  AND Record_Stat ='O' AND ONCE_AUTH='Y'
				   				)
  -- Commented By Nitesh Chaturvedi
	--and a.AUTH_STAT = 'A'
	and a.TransactionType = Nvl(pTransactionType,a.TransactionType)
	and a.LoadID = c.LoadID
	and a.RefType = Nvl(pRefType,a.RefType)
	and a.ProcessingFreq = Nvl(ipProcessingFreq,a.ProcessingFreq)
	--sandhya DT:-06/12/2006 OMIA retro start
	--start Bhaskar Akkubhotlu @ OMIA OMIA/UATR1/234 on 14th Jun 2006.
	--and c.Loadoverrideable <> 0--9NT1440-FCIS 9.2-Kernel-SFR#11926702
	--end Bhaskar Akkubhotlu @ OMIA OMIA/UATR1/234 on 14th Jun 2006.
	--sandhya DT:-06/12/2006 OMIA retro end
	--Pranesh-24/8/2004-AOS Bencmarking end

    and exists(select 1 from TxnLoadsTempTbl t where t.loadid = a.loadid and t.fundid = pFundID and keystring = ipKeystring)  --9NT1588 - FCIS 12.0.1_SUPPORT - SFR#17421238
	--order By  a.FundID;  --9NT1588_FCIS 12.0.4_SUPP_C#20322367B#18525596
	-- 9NT1588_FCIS 12.0.4_SUPP_C#20322367B#18525596 Starts
  --FCIS_12.4.0.0.0$HSBCHK_R10.3 :: UOB SEGMENT CHANGE R10.3 MALAR :: Start 
  UNION 
  Select  Distinct a.LoadID,a.FundID,a.GroupID,a.ApplyRetValOn,c.LoadDescription,c.AmountOrPercentage, c.LoadCalcMethod
	  --FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override starts
    --FCIS_12.1.0_IQA_SFR_21260323 starts
	   /*,a.fromentitytype fromentitytype
	   ,a.toentitytype toentitytype*/
     --FCIS_12.1.0_IQA_SFR_21260323 ends
    --FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override ends
	--Pranath UAT/640 RETRO WITH KERNEL  12-JUL-2019 STARTS
	,A.TRANSACTIONTYPE , A.REFTYPE
	--Pranath UAT/640 RETRO WITH KERNEL 12-JUL-2019 ENDS 
	from  FundLoadTbl a , LoadTbl c
	--Pranesh-24/8/2004-AOS Bencmarking start
	--Where clause is rearraged according to
	where  a.FundID = pFundID
	and a.RuleEffectiveDate = (Select MAX(b.RuleEffectivedate)
								--Pranesh-21/10/2004-SCF#18-FCIS5.9ITR1-start
								--Selecting the Max ruleeffective is wrong. If the previous ruleeffective date has the
								--load and the latest rule doesn't have the load then also in transaction the load
								--override details will appear. Hence selecting the Max Ruleeffective date from FundDemographicstbl.
				   				--from FundLoadTbl b
				   				from FundDemographicsTbl b
				   				--Pranesh-21/10/2004-SCF#18-FCIS5.9ITR1-end
				   				Where b.FundID=pFundID
				   				and b.RuleEffectiveDate <= ipRuleEffectiveDate
				   				--And  b.AUTH_STAT='A'
                  AND Record_Stat ='O' AND ONCE_AUTH='Y'
				   				)
  -- Commented By Nitesh Chaturvedi
	--and a.AUTH_STAT = 'A'
	and a.TransactionType = Nvl(pTransactionType,a.TransactionType)
	and a.LoadID = c.LoadID
	and a.RefType = Nvl(pRefType,a.RefType)
	and a.ProcessingFreq = Nvl(ipProcessingFreq,a.ProcessingFreq)
  and nvl(pkgUOBSegmentChange_custom.TUOBSEG,0)=1  --- this will get validated only in case of UOB Segment change
  --FCIS_12.4.0.0.0$HSBCHK_R10.3 :: UOB SEGMENT CHANGE R10.3 MALAR :: End
	UNION
SELECT Distinct a.LoadID,
       pFundID,
       a.GroupID,
       a.ApplyRetValOn,
       c.LoadDescription,
       c.AmountOrPercentage,
       c.LoadCalcMethod
       	  --FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override starts
	   /*,a.fromentitytype fromentitytype
	   ,a.toentitytype toentitytype*/
         --FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override ends
		--Pranath UAT/640 RETRO WITH KERNEL  12-JUL-2019 STARTS
		,A.TRANSACTIONTYPE , A.REFTYPE
		--Pranath UAT/640 RETRO WITH KERNEL  12-JUL-2019 ENDS
  FROM ProductLoadTbl a, LoadTbl c
 WHERE a.ProductID = Pkgallocationstructures.pkgUHTxnRecord.productid
   AND a.RuleEffectiveDate =
       (SELECT MAX(b.RuleEffectivedate)
          FROM ProductLoadTbl b
         WHERE b.ProductID = a.ProductID
           AND b.RuleEffectiveDate <= ipRuleEffectiveDate
           AND b.AUTH_STAT = 'A'
           AND (b.Record_stat = 'O' AND b.ONCE_AUTH = 'Y'))
   AND ((ApplyToProduct <> 0) Or EXISTS
        (SELECT 1
           FROM ProductFundLoadTbl d
          WHERE d.ProductID = a.ProductID
            AND d.RuleEffectiveDate = a.RuleEffectiveDate
            AND d.FundID = pFundID
            AND d.SeqNo = a.SeqNo))
   AND a.AUTH_STAT = 'A'
   AND a.Record_stat = 'O'
   AND a.ONCE_AUTH = 'Y'
   AND a.TransactionType = NVL(pTransactionType, a.TransactionType)
   AND a.LoadID = c.LoadID
   AND a.RefType = NVL(pRefType, a.RefType)
   AND a.ProcessingFreq = NVL(ipProcessingFreq, a.ProcessingFreq)
   and Pkgallocationstructures.pkgUHTxnRecord.productid <>'UT';
-- 9NT1588_FCIS 12.0.4_SUPP_C#20322367B#18525596 Ends
--fundid as input parameter
--ganesh changes starts--
cursor c_Load_Fund_PS(pKeystring  TxnLoadsTempTbl.Keystring%Type, PTransactionType fundLoadTbl.TransactionType%Type, pRefType fundLoadTbl.RefType%Type)
Is
--Pranath UAT/640   12-JUL-2019 STARTS
Select DISTINCT a.transactionnumber,a.fundid,a.loadid,a.groupid,c.LoadDescription,c.AmountOrPercentage, c.LoadCalcMethod, b.applyretvalon
--Pranath UAT/640  12-JUL-2019 ENDS
--FCIS 8.2.JFAM.2.0  - 9NT876 -- ITR1 -- SFR 427 Ravi Vadivel on 18-Feb-2009 -- Start
,b.reftype
--FCIS 8.2.JFAM.2.0  - 9NT876 -- ITR1 -- SFR 427 Ravi Vadivel on 18-Feb-2009 -- END
from TxnLoadsTempTbl a, Loadtbl c, Fundloadtbl b
where a.fundid = b.fundid
  and a.loadid = b.loadid
  and a.loadid = c.LOADID
--  and c.AUTH_STAT = 'A'
  and Keystring = pKeystring
  and b.reftype = pRefType
  --FCIS 8.2.JFAM.2.0  - 9NT876 -  SrinivasReddy on 19-Jan-2009 - Start
  --AND b.Transactiontype = PTransactionType;
  AND b.Transactiontype = PTransactionType
  AND B.RULEEFFECTIVEDATE = (SELECT MAX(RULEEFFECTIVEDATE)
                           FROM Funddemographicstbl
                          WHERE fundid = a.fundid
                           AND  RULEEFFECTIVEDATE <= ipRuleEffectiveDate
                           --AND AUTH_STAT='A'
                           AND Record_Stat ='O' AND ONCE_AUTH='Y');
--ganesh changes ends--

cursor c_Load_Group
is
SELECT  Distinct a.Loadid,a.groupid,a.applyretvalon, b.GroupDescription,d.LoadDescription,d.AmountOrPercentage , d.LoadCalcMethod
FROM  LoadGroupTbl a, GroupDefinitionTbl b  , LoadTbl d
WHERE  a.GroupID = nvl(ipFundOrGroupID,a.GroupID)
And b.GroupID=a.GroupID And b.AUTH_STAT = 'A'
And b.RuleEffectiveDate = a.RuleEffectiveDate
And a.RuleEffectiveDate = (Select MAX(RuleEffectivedate) From GroupDefinitionTbl c
Where c.RuleEffectiveDate <= ipRuleEffectiveDate and c.AUTH_STAT='A' and c.GroupID=a.GroupID)
and a.LoadID = d.LoadID
--sandhya DT:-06/12/2006 OMIA retro start
--start Bhaskar Akkubhotlu @ OMIA OMIA/UATR1/234 on 14th Jun 2006.
--and d.Loadoverrideable <> 0--9NT1440-FCIS 9.2-Kernel-SFR#11926702
--end Bhaskar Akkubhotlu @ OMIA OMIA/UATR1/234 on 14th Jun 2006.
--sandhya DT:-06/12/2006 OMIA retro end
ORDER By  a.GroupID;

cursor c_Load
is
SELECT  *  FROM  LoadTbl  WHERE  --AUTH_STAT = 'A'
--sandhya DT:-06/12/2006 OMIA retro start
--start Bhaskar Akkubhotlu @ OMIA OMIA/UATR1/234 on 14th Jun 2006.
--and
Record_Stat='O' and Once_Auth='Y' --Loadoverrideable <> 0--9NT1440-FCIS 9.2-Kernel-SFR#11926702
--end Bhaskar Akkubhotlu @ OMIA OMIA/UATR1/234 on 14th Jun 2006.
ORDER By  LoadId ;
--sandhya DT:-06/12/2006 OMIA retro end

--Joseph for HSBC upgrade start
--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
cursor c_TOB(pFundID	fundLoadTbl.FundID%Type)
is
Select Distinct TOBID 
from TOBMAINTENANCEHDRTBL_CUSTOM a,Loadgrouphdrtbl_Custom d
where a.AMCID = tAMCID
And ipRuleEffectiveDate between a.effectivestartDate and a.effectiveEnddate
and a.LoadgroupId = d.loadgroupid
and ipRuleEffectiveDate between d.effectivefromdate and d.effectivetodate
--And d.Disabled = 0
And a.TransactionType = ipTransactionType
and instr(a.APPLREFTYPE,ipreftype,1)  > 0
and a.Auth_stat = 'A'
and d.Auth_stat = 'A'
and Exists (Select 1
			From Fundgrouphdrtbl_Custom b,fundgroupdetailtbl_custom e
			Where e.FundGroupID = b.FundGroupID
			and a.FUNDGROUPID  = b.FundGroupID
			and b.Auth_stat = 'A'
			and ipRuleEffectiveDate between b.effectivefromdate  and b.effectivetodate
			and ipRuleEffectiveDate between e.FundEffFromDate  and e.FundEffToDate
			And (e.FundID = pFundID OR e.FundID = 'ALL')
			--And e.AuthType ='A'
			)
and Exists (select 1
			From Entitygrouphdrtbl_Custom c,Entitygroupdetailtbl_custom f
			Where f.EntityGroupID = c.EntityGroupID
			and a.ENTITYGROUPID = c.ENTITYGROUPID
			and c.Auth_stat = 'A'
			and ipRuleEffectiveDate between c.effectivefromdate and c.effectivetodate
			and ipRuleEffectiveDate between f.EntityEffFromDate  and f.EntityEffToDate
			and ((INSTR(tTxnIntermediary,f.EntityType ||'~'||f.EntityID ,1)>0) OR (f.EntityID ='ALL' AND INSTR(tTxnIntermediary,f.EntityType ||'~',1)>0))
			--and f.AuthType ='A'
			) 
order by TOBID;

cursor C_TOB_Load(pTOBID TOBMAINTENANCEHDRTBL_CUSTOM.TOBID%Type ,pFundID	fundLoadTbl.FundID%Type)
is
Select Distinct e.LoadID,c.LoadDescription,c.AmountOrPercentage, c.LoadCalcMethod,Max(e.Returnvalue) as Returnvalue 
			--,DECODE(c.LOWERBOUNDARYINCLUSIVE,0 ,MIN(e.SlabSeqNo),max(e.SlabSeqNo)) as SlabSeqNo
			,CASE c.LOWERBOUNDARYINCLUSIVE WHEN 0 THEN MIN(e.SlabSeqNo) ELSE max(e.SlabSeqNo) END as SlabSeqNo
			,e.TOBID
		    --Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 Start on 10-Oct-2012
		    ,a.FromEntityType
		    ,a.ToEntityType
		    --Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 End on 10-Oct-2012
			from   LoadTbl c, tobmaintenancedettbl_custom e 
			--Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 Start on 10-Oct-2012
			,loadgroupdetailtbl_custom a
			--Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 End on 10-Oct-2012				 
			-- Praveen UAT/4071 - Start
			,TOBMAINTENANCEHDRTBL_CUSTOM b
			-- Praveen UAT/4071 - End
where e.Tobid = pTOBID
and e.LoadID = c.LoadID
--and e.AuthType ='A'
and NVL(ipAmountApplied,tMinSlabAmount) BETWEEN e.SlabFromAmount and e.SlabToAmount
--Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 Start on 10-Oct-2012
AND a.loadid = c.loadid
--AND a.AuthType = 'A'
--Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 End on 10-Oct-2012
-- Praveen UAT/4071 - Start
AND e.loadid = a.loadid
--and a.AuthType = 'A'
AND e.TOBID = b.TOBID
AND b.LoadGroupID = a.LoadGroupID
AND b.Auth_stat = 'A'
-- Praveen UAT/4071 - End
GROUP BY e.LoadID,c.LoadDescription,c.AmountOrPercentage,c.LoadCalcMethod,e.TOBID
--Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 Start on 10-Oct-2012 
--,c.LOWERBOUNDARYINCLUSIVE;
--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
,c.LOWERBOUNDARYINCLUSIVE
,a.FromEntityType
,a.ToEntityType;
--Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 End on 10-Oct-2012 
--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
--Joseph for HSBC upgrade end

PROCEDURE Dbg(p_msg VARCHAR2)  IS
l_Msg     VARCHAR2(32767);
BEGIN
l_Msg := 'spGetLoadOvrdTempInfo_h_custom ==>'||p_Msg;
Debug.Pr_Debug('UT' ,l_Msg);
END Dbg;
---Pranath UAT/640 16-JUL-2019 Starts 
function sfinsertderivedload (p_fund_groupid fundLoadTbl.FundID%Type,
							  p_txntype Fundloadtbl.TransactionType%Type DEFAULT NULL,
							  p_Reftype Fundloadtbl.TransactionType%Type DEFAULT NULL)
---Pranath UAT/640 16-JUL-2019 Ends 
return boolean
is

TYPE RefCursor	IS  REF CURSOR;
c_derived_load	RefCursor;

type loadoverridetyp is record(
					loadid 				loadoverrideinfotemptbl.loadid%type,
					fundid 				loadoverrideinfotemptbl.fundid%type,
					groupid 			loadoverrideinfotemptbl.groupid%type,
					groupdescription	loadoverrideinfotemptbl.groupdescription%type
				);

loadoverriderec	loadoverridetyp;

tfundid			funddemographicstbl.fundid%type;
tgroupid		groupdefinitiontbl.groupid%type;

nextrow			exception;

tlclloadovdinfotemptbl	pkgTransactionStructures.tblloadovdinfotemptbl;
j						integer;

i						integer;


begin

	--Joseph for HSBC upgrade start
	--In dotnet, 3 new input parameters are further included, but this will not be supported by kernel so custom needs to support these input params.
	--spGetLoadOvrdTempInfo_h_custom is called from many places and hence building the entire logic again here for these does not make sense.
	--Hence, 3 new global variables will be created and these are to be assigned with values where this proc is called.
	--Here, in the code, those global variables assigned will be set and used and then later cleared once its use is done.
	--ipUnitholderID		:= pkgTxnBll_custom.ipUnitholderID; -- commented for FCIS_12.4.0.0.0$HSBCHK_R9 :: IUT Issue : Issu No :75
	ipTxnIntermediary	:= pkgTxnBll_custom.ipTxnIntermediary;
	--ipAmountApplied		:= pkgTxnBll_custom.ipAmountApplied; --FCIS_12.4.0.0.0$HSBCHK_R9 :: IUT Issue : Issu No :75
	--Joseph for HSBC upgrade end

	--FCIS_12.4.0.0.0$HSBCHK_R9 :: IUT Issue : Issu No :75 Changes starts
	ipUnitholderID		:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.UnitholderID;
	ipAmountApplied		:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.AmountApplied;
  
	dbg('ipUnitholderID     '  || pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.UnitholderID);
	dbg('ipAmountApplied    '  || pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.AmountApplied);	
	--FCIS_12.4.0.0.0$HSBCHK_R9 :: IUT Issue : Issu No :75 Changes Ends
	
	/*
	Note: Distinct is done under the assumption if transaction type is not passed, same load might be attached
	to different transaction types and more than one record may be there for the fund and load but derived load
	should be inserted only once.
	*/

	--Gothandaraman Starts Changes on 27-08-2004 For FCIS5.9 - Post ABSA Benchmarking
	-- If PkUseTable is true then Data should get inserted into LoadOverrideInfoTempTbl Else should get loaded in the PLSQL Table
	--IF NOT pkUseTable THEN
	IF pkUseTable THEN
		dbg('Inside sfinsertderivedload'||iptype);
		--Gothandaraman Ends Changes on 27-08-2004 For FCIS5.9 - Post ABSA Benchmarking
		if iptype = 'F' then

			--Joseph for HSBC upgrade start
			--Vazeem@HSBC FCIS6.5 UAT/1927 Start Perf Tuning
			--Opening cursor and inserting one by one record is taking a long time...
			--open c_derived_load for 
			--select distinct loadid,fundid,groupid,groupdescription from  loadoverrideinfotemptbl
			--where  keystring = ipKeyString and loadindicator = 'F' and fundid = p_fund_groupid order By  LoadID;
			Dbg('ipKeyString:'||ipKeyString);
			Dbg('p_fund_groupid:'||p_fund_groupid);
			Insert Into LoadOverrideInfoTempTbl (keystring,loadid,derivedloadid,
												fundid,loaddescription,amountorpercentage,
												groupid,groupdescription,applyretvalon,
												loadindicator,loadpercentage) 
										SELECT ipKeyString ,A.loadid,B.LoadId,
												A.FundID,B.Description,'P',
												A.GroupID,A.GroupDescription, null,
												'D', B.LoadPercentage 
										FROM	LoadOverrideInfoTempTbl A, DerivedLoadTbl B
										WHERE  	A.keystring = ipKeyString
										AND		A.LoadIndicator = 'F'
										AND		A.FUNDID = p_fund_groupid
										AND 	ParentLoadID 		= A.LoadId  --Vazeem@HSBC FCIS6.5 UAT/1958
										AND		DifferentialLoad 	= 'N';
												
			Dbg('No of recs inserted 1 here: '|| sql%rowcount);
			--Vazeem@HSBC FCIS6.5 UAT/1927 End Perf Tuning
			--Joseph for HSBC upgrade end
		
		elsif iptype = 'G' then

			--Joseph for HSBC upgrade start
			--Vazeem@HSBC FCIS6.5 UAT/1927 Start Perf Tuning
			--open c_derived_load for 
			--select distinct loadid,fundid,groupid,groupdescription from  loadoverrideinfotemptbl
			--where  keystring = ipKeyString and loadindicator = 'F' and groupid = p_fund_groupid order By  LoadID;
			Insert Into LoadOverrideInfoTempTbl (keystring,loadid,derivedloadid,
												Fundid,loaddescription,amountorpercentage,
												groupid,groupdescription,applyretvalon,
												loadindicator,loadpercentage) 
										SELECT ipKeyString ,A.loadid,B.LoadId,
												NULL,B.Description,'P',
												A.GroupID,A.GroupDescription, null,
												'D', B.LoadPercentage 
										FROM	LoadOverrideInfoTempTbl A, DerivedLoadTbl B
										WHERE  	A.keystring = ipKeyString
										AND		A.LoadIndicator = 'F'
										AND		A.Groupid = p_fund_groupid
										AND 	ParentLoadID 		= A.LoadId		--Vazeem@HSBC FCIS6.5 UAT/1958
										AND		DifferentialLoad 	= 'N';		
			Dbg('No of recs inserted 2 here: '|| sql%rowcount);										
			--Vazeem@HSBC FCIS6.5 UAT/1927 End Perf Tuning
			--Joseph for HSBC upgarde end
			
		else
			--Joseph for HSBC upgarde start
			--Vazeem@HSBC FCIS6.5 UAT/1927 Start Perf Tuning
			--open c_derived_load for 
			--select distinct loadid,fundid,groupid,groupdescription from  loadoverrideinfotemptbl
			--where  keystring = ipKeyString and loadindicator = 'F' order By  LoadID;
			Insert Into LoadOverrideInfoTempTbl (keystring,loadid,derivedloadid,
												FUNDID,loaddescription,amountorpercentage,
												GroupID,GroupDescription,applyretvalon,
												loadindicator,loadpercentage) 
										SELECT ipKeyString ,A.loadid,B.LoadId,
												NULL, B.Description,'P',
												NULL, NULL, null,
												'D', B.LoadPercentage 
										FROM	LoadOverrideInfoTempTbl A, DerivedLoadTbl B
										WHERE  	A.keystring = ipKeyString
										AND		A.LoadIndicator = 'F'
										AND 	ParentLoadID 		= A.LoadId		--Vazeem@HSBC FCIS6.5 UAT/1958
										AND		DifferentialLoad 	= 'N';
			Dbg('No of recs inserted 3 here: '|| sql%rowcount);		
			--Vazeem@HSBC FCIS6.5 UAT/1927 End Perf Tuning							
			--Joseph for HSBC upgarde end
		end if;		

		--Joseph for HSBC upgarde start
		--Vazeem@HSBC FCIS6.5 UAT/1927 Start Perf Tuning
		/*
		loop

			fetch c_derived_load into loadoverriderec;
			exit when c_derived_load%notfound;

			if iptype = 'F' then
				tfundid 	:= loadoverriderec.fundid;
				tgroupid 	:= loadoverriderec.groupid;
			elsif iptype = 'G' then
				tfundid 	:= null;
				tgroupid 	:= loadoverriderec.groupid;
			else
				tfundid 	:= null;
				tgroupid 	:= null;
			end if;
			Dbg('Before Inserting LoadOverrideInfoTempTbl');
			Insert Into LoadOverrideInfoTempTbl
			(keystring,loadid,derivedloadid,fundid,loaddescription,amountorpercentage,groupid,groupdescription
				,applyretvalon,loadindicator,loadpercentage)
			select ipKeyString ,loadoverriderec.loadid,LoadId,tfundId,Description,'P',tgroupId,loadoverriderec.groupdescription,
			null,'D',LoadPercentage
			--Begin Changes: Anurdha.H: FCIS6.4-fund mgr fee changes: 23-Aug-2006
			--from DerivedLoadTbl where ParentLoadID = to_char(loadoverriderec.loadid);
			from	DerivedLoadTbl
			where	ParentLoadID 		= to_char(loadoverriderec.loadid)
			and		DifferentialLoad 	= 'N';
			--End Changes: Anurdha.H: FCIS6.4-fund mgr fee changes: 23-Aug-2006

		end loop;
		*/
		--Vazeem@HSBC FCIS6.5 UAT/1927 End Perf Tuning
		
		--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/208 - 01-Jul-2004 - Start)
		IF ipProcessingFreq = 'A' THEN
			if c_derived_load%IsOpen THEN
				close c_derived_load;
			end if;

			if iptype = 'F' then
				open c_derived_load for
					select distinct inherentfee loadid,fundid from fundformulatbl
					where  fundid = p_fund_groupid
					and ruleeffectivedate = (select max(ruleeffectivedate) from fundformulatbl
											where  fundid = p_fund_groupid
											and ruleeffectivedate <= ipRuleEffectiveDate
											--and authtype = 'A'
											)
					--and authtype = 'A'
					--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start
					and inherentfee is not null
					--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End
					union
					select distinct inherentincentive loadid,fundid from fundformulatbl
					where  fundid = p_fund_groupid
					and ruleeffectivedate = (select max(ruleeffectivedate) from fundformulatbl
											where  fundid = p_fund_groupid
											and ruleeffectivedate <= ipRuleEffectiveDate
											--and authtype = 'A'
											)
					--and authtype = 'A'
					--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start
					and inherentincentive is not null
					--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End
					order By  LoadID;
				loop
					fetch c_derived_load into loadoverriderec.loadid, loadoverriderec.fundid;
					exit when c_derived_load%notfound;

					Insert Into LoadOverrideInfoTempTbl
					(keystring,loadid,derivedloadid,fundid,loaddescription,amountorpercentage,groupid,groupdescription
						,applyretvalon,loadindicator,loadpercentage)
					select ipKeyString ,loadoverriderec.loadid,LoadId,loadoverriderec.fundid,Description,'P'
					,null,null, null,'D',LoadPercentage
					from DerivedLoadTbl where ParentLoadID = to_char(loadoverriderec.loadid)
					AND  DifferentialLoad = 'N'; 	--Vazeem@HSBC FCIS6.5 UAT/1958
				end loop;
			end if;
		END IF;
		--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/208 - 01-Jul-2004 - End)
		--Joseph for HSBC upgarde end

	ELSE
	 Dbg('pkgTransactionStructures.pkloadovdinfotemptbl.count '||pkgTransactionStructures.pkloadovdinfotemptbl.count);
		if pkgTransactionStructures.pkloadovdinfotemptbl.count > 0 then

			Dbg('Before For Loop');
			--Gothandaraman starts Changes on 27-09-2004 For FCIS 5.9 - Post ABSA BenchMarking
			--for tcount in pkgTransactionStructures.pkloadovdinfotemptbl.first .. pkgTransactionStructures.pkloadovdinfotemptbl.last
			for i in pkgTransactionStructures.pkloadovdinfotemptbl.first .. pkgTransactionStructures.pkloadovdinfotemptbl.last
			--Gothandaraman Ends Changes on 27-09-2004 For FCIS 5.9 - Post ABSA BenchMarking
			loop
				--Joseph added from kernel changes on 9-sept-2016 start
				IF PKGTRANSACTIONSTRUCTURES.PKLOADOVDINFOTEMPTBL(I).FUNDID = P_FUND_GROUPID THEN 
				--Joseph added from kernel changes on 9-sept-2016 end
					begin
						Dbg('Inside For Loop');
						Dbg('pkgTransactionStructures.pkloadovdinfotemptbl(i).loadindicator '||pkgTransactionStructures.pkloadovdinfotemptbl(i).loadindicator);
						if pkgTransactionStructures.pkloadovdinfotemptbl(i).loadindicator <> 'F' then
							raise nextrow;
						end if;

						if iptype = 'F' then
							tfundid 	:= pkgTransactionStructures.pkloadovdinfotemptbl(i).fundid;
							tgroupid 	:= pkgTransactionStructures.pkloadovdinfotemptbl(i).groupid;
						elsif iptype = 'G' then
							tfundid 	:= null;
							tgroupid 	:= pkgTransactionStructures.pkloadovdinfotemptbl(i).groupid;
						else
							tfundid 	:= null;
							tgroupid 	:= null;
						end if;

					for eachrec in (select ipKeyString
											,pkgTransactionStructures.pkloadovdinfotemptbl(i).loadid as parentloadid
											,LoadId
											,tfundId
											,Description
											,'P'
											,tgroupId
											,pkgTransactionStructures.pkloadovdinfotemptbl(i).groupdescription
											,null
											,'D'
											,LoadPercentage
									from DerivedLoadTbl
									where ParentLoadID = to_char(pkgTransactionStructures.pkloadovdinfotemptbl(i).loadid)
									--Begin Add: Anuradha.H: FCIS6.4-Fund MGr fee changes: 23-Aug-2006
									and DifferentialLoad = 'N'
									--End Add: Anuradha.H: FCIS6.4-Fund MGr fee changes: 23-Aug-2006
									)
					loop
						j := tlclloadovdinfotemptbl.count+1;
						tlclloadovdinfotemptbl(j).keystring := ipKeyString;
						tlclloadovdinfotemptbl(j).loadid := eachrec.parentloadid;
						tlclloadovdinfotemptbl(j).derivedloadid := eachrec.LoadId;
						tlclloadovdinfotemptbl(j).fundid := tfundId;
						tlclloadovdinfotemptbl(j).loaddescription := eachrec.Description;
						tlclloadovdinfotemptbl(j).amountorpercentage := 'P';
						tlclloadovdinfotemptbl(j).groupid := tgroupId;
						tlclloadovdinfotemptbl(j).groupdescription := pkgTransactionStructures.pkloadovdinfotemptbl(i).groupdescription;
						tlclloadovdinfotemptbl(j).applyretvalon := null;
						tlclloadovdinfotemptbl(j).loadindicator := 'D';
						tlclloadovdinfotemptbl(j).loadpercentage := eachrec.LoadPercentage;
			   	  --FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override starts
			    	tlclloadovdinfotemptbl(j).fromentitytype :=NULL;
			      tlclloadovdinfotemptbl(j).toentitytype   :=NULL;
			      --FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override ends
					end loop;


					exception
						when nextrow then
							--FCIS_12.4.0.0.0$HSBCHK_R18:: Sonar Fix :: Bidisha :: 23-Nov-2020 :: Starts
							--null;
							Dbg('Going into nextrow exception');
							--FCIS_12.4.0.0.0$HSBCHK_R18:: Sonar Fix :: Bidisha :: 23-Nov-2020 :: Ends
					end;
				--Joseph added from kernel changes on 9-sept-2016 start
				END IF;
				--Joseph added from kernel changes on 9-sept-2016 end
			end loop;
			
			--Joseph for HSBC upgrade start
			--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start)
			--end if; Vazeem, commented this, as End if is there down
			--AFS Retro Hari@Blore 28/11/2005(Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End)
			--AFS Retro Hari@Blore 28/11/2005(Sudhakar@AFS-LIVE5.7/680 on 18-Jan-2005 Start)
			Dbg('VASU333 COMES HERE');
			Dbg('VASU333 ipProcessingFreq'||ipProcessingFreq);
			Dbg('VASU333 tfundId'||p_fund_groupid);
			Dbg('VASU333 ipRuleEffectiveDate'||ipRuleEffectiveDate);

			IF ipProcessingFreq = 'A' THEN
				--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start
				if iptype = 'F' then
				--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End
					for eachrec in (select distinct inherentfee loadid,fundid from fundformulatbl
								--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start
								--where  fundid = tfundId
								where  fundid = p_fund_groupid
								--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End
								and ruleeffectivedate = (select max(ruleeffectivedate) from fundformulatbl
														--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start
														--where  fundid = tfundId
														where  fundid = p_fund_groupid
														--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End
														and ruleeffectivedate <= ipRuleEffectiveDate
														--and authtype = 'A'
														)
								--and authtype = 'A'
								--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start
								and inherentfee is not null
								--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End
								union
								select distinct inherentincentive loadid,fundid from fundformulatbl
								--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start
								--where  fundid = tfundId
								where  fundid = p_fund_groupid
								--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End
								and ruleeffectivedate = (select max(ruleeffectivedate) from fundformulatbl
														--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start
														--where  fundid = tfundId
														where  fundid = p_fund_groupid
														--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End
														and ruleeffectivedate <= ipRuleEffectiveDate
														--and authtype = 'A'
														)
								--and authtype = 'A'
								--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start
								and inherentincentive is not null
								--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End
								order By  LoadID
								)
					loop

						Dbg('VASU333 LOADID='||to_char(eachrec.loadid));

						for eachDerrec in (select eachrec.loadid ParentLoadID,LoadId,eachrec.fundid,Description,LoadPercentage
											from DerivedLoadTbl where ParentLoadID = to_char(eachrec.loadid)
											AND  DifferentialLoad = 'N' 	--Vazeem@HSBC FCIS6.5 UAT/1958
										)
						loop
							Dbg('VASU333 derivedloadid='||eachDerrec.LoadId);
							Dbg('VASU333 parentloadid='||eachDerrec.parentloadid);
							j := tlclloadovdinfotemptbl.count+1;
							tlclloadovdinfotemptbl(j).keystring := ipKeyString;
							tlclloadovdinfotemptbl(j).loadid := eachDerrec.parentloadid;
							tlclloadovdinfotemptbl(j).derivedloadid := eachDerrec.LoadId;
							tlclloadovdinfotemptbl(j).fundid := eachDerrec.fundid;
							tlclloadovdinfotemptbl(j).loaddescription := eachDerrec.Description;
							tlclloadovdinfotemptbl(j).amountorpercentage := 'P';
							tlclloadovdinfotemptbl(j).groupid := null;
							tlclloadovdinfotemptbl(j).groupdescription := null;
							tlclloadovdinfotemptbl(j).applyretvalon := null;
							tlclloadovdinfotemptbl(j).loadindicator := 'D';
							tlclloadovdinfotemptbl(j).loadpercentage := eachDerrec.LoadPercentage;
							--Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 Start on 10-Oct-2012
							tlclloadovdinfotemptbl(j).fromentitytype :=NULL;
							tlclloadovdinfotemptbl(j).toentitytype   :=NULL;
							--Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 End on 10-Oct-2012
						end loop;
						Dbg('VASU333 AT THE END OF FIRST LOOP');
					end loop;
				--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 Start
				end if;
				--Vasuki@AFS-LIVE5.7/756 On 19/May/2005 End
			END IF;
			--AFS Retro Hari@Blore 28/11/2005(Sudhakar@AFS-LIVE5.7/680 on 18-Jan-2005 End)
			--Joseph for HSBC upgrade end
			
			Dbg('tlclloadovdinfotemptbl.count '||tlclloadovdinfotemptbl.count);
			if tlclloadovdinfotemptbl.count > 0 then
				for j in tlclloadovdinfotemptbl.first .. tlclloadovdinfotemptbl.last loop

					tcount := pkgTransactionStructures.pkloadovdinfotemptbl.count+1;
					Dbg('tcount '||tcount);
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).keystring := tlclloadovdinfotemptbl(j).KeyString;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid := tlclloadovdinfotemptbl(j).LoadID;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).derivedloadid := tlclloadovdinfotemptbl(j).derivedloadid;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid := tlclloadovdinfotemptbl(j).FundID;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loaddescription := tlclloadovdinfotemptbl(j).LoadDescription;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).amountorpercentage := tlclloadovdinfotemptbl(j).amountorpercentage;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid := tlclloadovdinfotemptbl(j).GroupID;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupdescription := tlclloadovdinfotemptbl(j).groupdescription;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).applyretvalon := tlclloadovdinfotemptbl(j).ApplyRetValOn;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadindicator := tlclloadovdinfotemptbl(j).loadindicator;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadcalcmethod := tlclloadovdinfotemptbl(j).loadcalcmethod;
					----FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override starts
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fromentitytype :=tlclloadovdinfotemptbl(j).fromentitytype;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).toentitytype :=tlclloadovdinfotemptbl(j).toentitytype;
					----FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override ends
					DBG('Assignment FOR INDICATOR HAPPENED-->'||tlclloadovdinfotemptbl(j).loadindicator);
					DBG('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadindicator-->'||tcount||'-->'||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadindicator);
					
					---Pranath UAT/640 16-JUL-2019 Starts 
					IF ipTransactionType IS NOT NULL AND ipRefType IS NOT NULL THEN
						pkgTransactionStructures.pkloadovdinfotemptbl(tcount).TransactionType	:= NVL(p_txntype,ipTransactionType);				
						pkgTransactionStructures.pkloadovdinfotemptbl(tcount).Reftype			:= NVL(p_Reftype,ipRefType);
						DBG('Assignment done-->'||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).TransactionType||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).Reftype||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid);
					END IF;
					---Pranath UAT/640 16-JUL-2019 Ends 
					dbg('tCount '||tCount);
					dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid);
					dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid);
					dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid);
					Dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).PROJECTEDRETURNVALUE '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).PROJECTEDRETURNVALUE);
				end loop;
			end if;

			tlclloadovdinfotemptbl.delete;
		end if;--pkgTransactionStructures.pkloadovdinfotemptbl.count

	END IF;--pkUseTable
Dbg('Succesfully returning from sfInsertderivedLoad');
return true;

exception
	when no_data_found then
	 Dbg('Inside no data found..');
		tlclloadovdinfotemptbl.delete;
		pkgTransactionStructures.pkloadovdinfotemptbl.delete;
		return false;
	when others then
	 Dbg(substr(sqlerrm,1,255));
		tlclloadovdinfotemptbl.delete;
		pkgTransactionStructures.pkloadovdinfotemptbl.delete;
		return false;
end;

--Sanjay Ajit @ HSBCUKTA UAT 12.4/Sprint 4 Release Changes on 27th November 2018 Starts
FUNCTION FNINOUTFLOWBREANCH(P_FUNDID         IN VARCHAR2,
							P_TXNTYPE        IN VARCHAR2,
							P_INFLOW_BREACH  OUT NUMBER,
							P_OUTFLOW_BREACH OUT NUMBER,
							P_TOTALUNITS     OUT NUMBER,
							P_FUNDPRICE      OUT NUMBER,
							P_ERR_CODE       IN OUT VARCHAR2,
							P_ERR_PARAMS     IN OUT VARCHAR2)
RETURN BOOLEAN IS
	LFUNDCORPUSAMOUNT    NUMBER := 0;
	LINFLOWBREACHFACTOR  GENERALOPERATINGRULESTBL.INFLOWBREACHFACTOR%TYPE;
	LOUTFLOWBREACHFACTOR GENERALOPERATINGRULESTBL.OUTFLOWBREACHFACTOR%TYPE;
BEGIN

	BEGIN
		DBG('Inside the begin to fetch the unit balance ' || P_FUNDID);
		SELECT NVL(OUTSTANDINGUNITS, 0) AS TOTALUNITS
		INTO P_TOTALUNITS
		FROM BODOUTSTANDINGUNITSTBL A
		WHERE A.FUNDID = P_FUNDID;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			DBG('inside no data found');
			P_TOTALUNITS := 0;
	END;
	DBG('after the total units found ' || P_TOTALUNITS);
	BEGIN
		SELECT REALNAVPERUNIT
		INTO P_FUNDPRICE
		FROM FUNDPRICEHDRTBL
		WHERE FUNDID = P_FUNDID
		AND EFFECTIVEDATE = (SELECT EFFECTIVEDATE
		FROM FUNDPRICEHDRTBL
		WHERE FUNDID = P_FUNDID
		AND AUTH_STAT = 'A'
		AND LATESTPRICE <> 0)
		AND AUTH_STAT = 'A';
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			DBG('No data found in sfGetfundprice');
			P_FUNDPRICE := 0;
		WHEN OTHERS THEN
			DBG('In when others of sfGetfundprice ' || SQLERRM);
			P_FUNDPRICE := 0;
	END;

	DBG('l_toalunits and lfundprice ' || P_TOTALUNITS || ' ' ||
	P_FUNDPRICE || ' ' || LFUNDCORPUSAMOUNT);

	LFUNDCORPUSAMOUNT := LFUNDCORPUSAMOUNT + (P_TOTALUNITS * P_FUNDPRICE);

	DBG('lfundcorpusamount ' || LFUNDCORPUSAMOUNT);

	BEGIN
		SELECT INFLOWBREACHFACTOR, OUTFLOWBREACHFACTOR
		INTO LINFLOWBREACHFACTOR, LOUTFLOWBREACHFACTOR
		FROM GENERALOPERATINGRULESTBL A
		WHERE A.FUNDID = P_FUNDID
		AND NVL(A.DILUTIONLEVYAPPLICABLE, 'N') = 'Y'
		AND A.RULEEFFECTIVEDATE =
		(SELECT MAX(B.RULEEFFECTIVEDATE)
		FROM FUNDDEMOGRAPHICSTBL B
		WHERE LATESTRULE <> 0
		AND AUTH_STAT = 'A'
		AND A.FUNDID = B.FUNDID);
		DBG('the inflow breach factor ' || LINFLOWBREACHFACTOR);
		DBG('the outflow breach factor ' || LOUTFLOWBREACHFACTOR);
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			LINFLOWBREACHFACTOR  := 0;
			LOUTFLOWBREACHFACTOR := 0;
		WHEN OTHERS THEN
			DBG('failed in fetching the inflow breach factor');
			P_ERR_CODE   := 'i-fail';
			P_ERR_PARAMS := '';
			RETURN FALSE;
	END;
	P_INFLOW_BREACH  := LFUNDCORPUSAMOUNT * (LINFLOWBREACHFACTOR / 100);
	P_OUTFLOW_BREACH := LFUNDCORPUSAMOUNT * (LOUTFLOWBREACHFACTOR / 100);
	DBG('inflowbreach ' || P_INFLOW_BREACH);
	DBG('outflowbreach ' || P_OUTFLOW_BREACH);
	RETURN TRUE;
END FNINOUTFLOWBREANCH;

PROCEDURE SPEVALUDATEDLLOAD(IPKEYSTRING VARCHAR2)
AS
	L_INFLOW_BREACH  		NUMBER;
	L_OUTFLOW_BREACH 		NUMBER;
	L_TOTAL_UNITS    		NUMBER;
	L_FUND_PRICE     		NUMBER;
	L_TRANSACTION_AMOUNT 	NUMBER;
	L_BOOLEAN				BOOLEAN;
BEGIN
	L_BOOLEAN := FALSE;
	DBG('Starst spevaludatedlload');
	BEGIN
		SELECT GROSSAMTINFBCCY
		INTO L_TRANSACTION_AMOUNT
		FROM ALLOCATIONTEMPTBL
		WHERE KEYSTRING = IPKEYSTRING
		AND FUNDID = PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FUNDID;
		EXCEPTION
			WHEN OTHERS THEN
				DBG('The allocation temp tbl failed ' || SQLERRM);
				L_TRANSACTION_AMOUNT := 0;
		END;
	DBG('l_transaction_amount '||L_TRANSACTION_AMOUNT);
	IF NOT FNINOUTFLOWBREANCH(PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.FUNDID,
		PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.TRANSACTIONTYPE,
		L_INFLOW_BREACH,
		L_OUTFLOW_BREACH,
		L_TOTAL_UNITS,
		L_FUND_PRICE,
		PKGERROR.ERRORCODE,
		PKGERROR.DESCRIPTION) THEN
		DBG('In flow breach and the outflow breach is not got');
	END IF;
	IF PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.TRANSACTIONTYPE IN('01','02','54')
	AND L_TRANSACTION_AMOUNT > L_INFLOW_BREACH THEN
		DBG('the inflow breach limit breached so setting the boolean to true');
		L_BOOLEAN := TRUE;
	END IF;
	IF PKGTRANSACTIONBLL.PKGTXN.V_CONSOLIDATEDTXNTBL.TRANSACTIONTYPE IN('03','04')
	AND L_TRANSACTION_AMOUNT > L_OUTFLOW_BREACH THEN
		DBG('the outflow breach limit breached so setting the boolean to true');
		L_BOOLEAN := TRUE;
	END IF;
EXCEPTION 
	WHEN OTHERS THEN
	Dbg('Failed In SPEVALUDATEDLLOAD');
END SPEVALUDATEDLLOAD;
--Sanjay Ajit @ HSBCUKTA UAT 12.4/Sprint 4 Release Changes on 27th November 2018 Ends
BEGIN
	Dbg('Inside spGetLoadOvrdTempInfo_h_custom');
	Dbg('ipFundOrGroupID'||ipFundOrGroupID);
	Dbg('ipTransactionType'||ipTransactionType);
	Dbg('ipRefType'||ipRefType);

	opErrorCode	:= 'I-FAIL';
	Dbg('Value of ipUseTbl'||ipUseTbl);
	--Changed By Amit 23/05/2005 Start
	IF ipUseTbl = 'TRUE' THEN
		ipUseTable	:=	TRUE;
	ELSIF ipUseTbl = 'FALSE' THEN
		ipUseTable	:=	FALSE;
	END IF;
	--Changed By Amit 23/05/2005 Start
	--Gothandaraman Starts Changes on 27-08-2004 For FCIS5.9 - Post ABSA Benchmarking
	--Gothandaraman Starts Changes on 01-06-2005 For FCIS 6.0 - .Net Porting Related Changes
	--Dervied Load Details are not getting Fetched in Transaction Load Override details
	PkUseTable := ipUseTable;
	--Gothandaraman Ends Changes on 01-06-2005 For FCIS 6.0 - .Net Porting Related Changes
	-- If PkUseTable is true then Data should get inserted into LoadOverrideInfoTempTbl Else should get loaded in the PLSQL Table
	--IF NOT ipUseTable THEN

	IF ipUseTable THEN
	--Gothandaraman Ends Changes on 27-08-2004 For FCIS5.9 - Post ABSA Benchmarking
		Dbg('Deleting LoadOverrideInfoTempTbl');
		Delete from LoadOverrideInfoTempTbl where keystring = ipKeyString;
	ELSE
		pkgTransactionStructures.pkloadovdinfotemptbl.delete;
	END IF;
	Dbg(' ipType '||ipType );
	--FCIS_12.0.4_IUT-Dilutionlevy-SFR#14 Starts
	--PNTFLX02002-FCIS12.0.4_MAT_ISSUE_19321388 Starts
	dbg('pkgAllocationStructures.pkgUHTxnRecord.Productid'||pkgAllocationStructures.pkgUHTxnRecord.Productid);
	dbg('just before dilution leve...'||Pkgallocationstructures.pkgUHTxnRecord.TxnCategory);
	ipTxnCategory:=Pkgallocationstructures.pkgUHTxnRecord.TxnCategory;--FCIS12.0.4_SFR#19420343
	--Tarun@HSBC 12.4.0.7.2 Changes Retro 19-Nov-2018 Start
	/*
	If NVL(pkgAllocationStructures.pkgUHTxnRecord.Productid,'UT') ='UT' Then
		If ipTransactionType in ('01','02','03','04','54') then
			pkgdilutionlevy.spevaludatedlload(ipKeyString);
		End if;
	End If;
	*/
	--Tarun@HSBC 12.4.0.7.2 Changes Retro 19-Nov-2018 End
	
	Pkgallocationstructures.pkgUHTxnRecord.TxnCategory:=nvl(ipTxnCategory,Pkgallocationstructures.pkgUHTxnRecord.TxnCategory);--FCIS12.0.4_SFR#19420343
	dbg('just after dilution leve...'||Pkgallocationstructures.pkgUHTxnRecord.TxnCategory);
	/*if ipTransactionType in ('01','02','03','04','54') then
	pkgdilutionlevy.spevaludatedlload(ipKeyString);
	end if;*/
	--PNTFLX02002-FCIS12.0.4_MAT_ISSUE_19321388 Ends
	--FCIS_12.0.4_IUT-Dilutionlevy-SFR#14 Ends
	--Joseph for HSBC upgrade start
	--Harini FCIS6.5 FCIS 6.5.0.12.0HSBCHK Lux Commission Start
	ttobinserted := False;		
	--Harini FCIS6.5 FCIS 6.5.0.12.0HSBCHK Lux Commission End
	--Joseph for HSBC upgrade end
	
	If ipType = 'F' Then		
		--Joseph for HSBC upgrade start
		--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
		SELECT MODULEID ,AgentCode,BranchCode
		INTO   tModuleId,tAgentCode,tBranchCode
		FROM MODULEPROFILESYN
		WHERE MODULETYPE='FMG'
		--Ashok@HSBC FCIS 6.5 UAT/3680		
		--There was no handling fro Distributor schema, hence the change
		--AND AMCID= (SELECT INSTALLEDENTITYID FROM FCISINSTALLEDENTITYTBL
		--			WHERE 	INSTALLEDENTITYTYPE	= 'M');
		AND (AMCID= (SELECT INSTALLEDENTITYID FROM FCISINSTALLEDENTITYTBL WHERE 	INSTALLEDENTITYTYPE	= 'M') OR
		DISTRIBUTORID =(SELECT INSTALLEDENTITYID FROM FCISINSTALLEDENTITYTBL WHERE 	INSTALLEDENTITYTYPE	= 'D'));
		
		Dbg ('tModuleID'||tModuleID);
		
		IF tTOBApplicable = 2 THEN				
			spCmnCheckClientCtry('TOBAPPLICABLE', tTOBApplicable, tModuleID);
		END IF;	
		Dbg('tTOBApplicable'||tTOBApplicable);
		Dbg('ipFundOrGroupID'||ipFundOrGroupID);
    -----FCIS_12.4.0.0.0$HSBCHK_R10.3 :: UOB SEGMENT CHANGE R10.3 ::Arkadeep :: 19-SEP-2019 :: STARTS
    spcmncheckclientctry('AFSSPECIFIC',vAFSSPECIFIC,PkgGlobal.ModuleID);
    DBG('checking before inserting target data AFSSPECIFIC is--> '||vAFSSPECIFIC);
    DBG('before inserting target data pkgUOBSegmentChange_custom.UOBPKMODULEID is--> '||pkgUOBSegmentChange_custom.UOBPKMODULEID);
    IF pkgUOBSegmentChange_custom.UOBPKMODULEID IS NOT NULL and vAFSSPECIFIC <>0 THEN
      DBG('Assigning Target Moduleid --->'||pkgUOBSegmentChange_custom.UOBPKMODULEID);
      tModuleId := pkgUOBSegmentChange_custom.UOBPKMODULEID;
    END IF;
    IF pkgUOBSegmentChange_custom.UOBPKBRANCHCODE IS NOT NULL and vAFSSPECIFIC <>0 THEN
      DBG('Assigning Target BRANCHCODE ---> '||pkgUOBSegmentChange_custom.UOBPKBRANCHCODE);
      tAgentCode :=pkgUOBSegmentChange_custom.UOBPKBRANCHCODE;
    END IF;
    IF pkgUOBSegmentChange_custom.UOBPKAGENTCODE IS NOT NULL and vAFSSPECIFIC <>0 THEN
      DBG('Assigning Target AGENTCODE --->'||pkgUOBSegmentChange_custom.UOBPKAGENTCODE);
      tBranchCode :=pkgUOBSegmentChange_custom.UOBPKAGENTCODE;
    END IF;
    -----FCIS_12.4.0.0.0$HSBCHK_R10.3 :: UOB SEGMENT CHANGE R10.3 ::Arkadeep :: 19-SEP-2019 :: STARTS
		
		
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: 1302 :: Ajay Varma R :: 14-July-2016 :: Start
		--Moved this fetching of AMC id below as its required only for TOB Applicable
		--AMCID Selection
		/*Begin		
			Select a.AMCID
			into tAMCID
			From FundDemographicsTbl a
			Where a.Fundid = ipFundOrGroupID
			And a.LatestRule <> 0
			And a.Auth_stat = 'A';
		Exception
		When Others Then
			Raise;
		End;		
		Dbg('tAMCID'||tAMCID);*/
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: 1302 :: Ajay Varma R :: 14-July-2016 :: End
		
		--Validation For Maximumintailcharge
		Begin
			Select a.MAXIMUMINITIALCHARGE --,a.APPLIEDPRICEBASIS
			into tMaximuminitialcharge --, tAppliedPriceBasis
			From fundcustominfotbl_custom a
			Where a.Fundid = ipFundOrGroupID
			And a.RuleEffectivedate = (Select MAX(b.RuleEffectivedate) 
										from FundDemographicsTbl b 				   				
										Where b.FundID=ipFundOrGroupID
										And b.RuleEffectiveDate <= ipRuleEffectiveDate
										And b.latestrule <> 0
										And  b.Auth_stat='A')
			--And a.Authtype = 'A'
			;		
		Exception
			When NO_DATA_FOUND Then
				DBg('Inside no data found..');
				tMaximuminitialcharge := 0;
			When Others Then
				tMaximuminitialcharge := 0;
		End;		
		
		IF tTOBApplicable <> 0 AND ipProcessingFreq = 'A' Then		
			
			Dbg('ipAmountApplied FBC'||ipAmountApplied);
			Dbg('ipTransactionType '||ipTransactionType);
			
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: 1302 :: Ajay Varma R :: 14-July-2016 :: Start
			--AMCID Selection
			Begin		
				Select a.AMCID
				into tAMCID
				From FundDemographicsTbl a
				Where a.Fundid = ipFundOrGroupID
				And a.LatestRule <> 0
				And a.Auth_stat = 'A';
			Exception
			When NO_DATA_FOUND Then
				DBg('Inside no data found..');
				Raise;
			When Others Then
				Raise;
			End;		
			Dbg('tAMCID'||tAMCID);
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: 1302 :: Ajay Varma R :: 14-July-2016 :: End
			
			If ipTransactionType in ('01','02') Then
				tTxnIntermediary := ipTxnIntermediary;
				Dbg('TransactionType'||ipTransactionType);
							
				Dbg('RuleEffectiveDate'||ipRuleEffectiveDate);
				Dbg('FundID'||ipFundOrGroupID);
				
				Dbg('ipTxnIntermediary'||ipTxnIntermediary);
				
				--FCIS_12.4.0.0.0$HSBCHK_R9 :: IUT Issue : Issu No :75 Changes starts
				ipUnitholderID		:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.UnitholderID; 
				ipAmountApplied		:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.AmountApplied;
				
				Dbg('ipUnitholderID     :'||ipUnitholderID);
				Dbg('ipAmountApplied    :'||ipAmountApplied);
				--FCIS_12.4.0.0.0$HSBCHK_R9 :: IUT Issue : Issu No :75 Changes Ends
				
				IF ipTxnIntermediary IS NULL And ipUnitholderID IS NOT NULL THEN
					Dbg('ipUnitholderID'||ipUnitholderID);	
				
					SELECT Auth_stat
					INTO tUHAuthRejectStatus
					FROM UnitholderTbl
					WHERE UnitholderID = ipUnitholderID
					AND ROWNUM < 2
					ORDER BY Auth_stat;
					
					Dbg('tUHAuthRejectStatus'||tUHAuthRejectStatus);
					pkgTxnIntermediary.spGetDefaultTxnIntermediaries(
											ipKeyString,
											0,
											ipUnitholderID,
											tAgentCode,
											tBranchCode,
											0, --no insert into table
											'N', --commit flag,
											ipFundOrGroupID,
											ipTransactionType,
											tModuleID,
											ipRuleEffectiveDate,
											pkgError.ErrorCode,
											pkgError.ErrorNumber,
											pkgError.Description
											,tUHAuthRejectStatus
                                            );
                    if pkgError.ErrorCode <> 'I-SUCCESS' then
                        RAISE tLoadException;
                    end if;
                    Dbg('pkgTxnIntermediary.pkgTxnIntermediaryTbl.Count'||pkgTxnIntermediary.pkgTxnIntermediaryTbl.Count);
					IF pkgTxnIntermediary.pkgTxnIntermediaryTbl.Count > 0 THEN
						for i in pkgTxnIntermediary.pkgTxnIntermediaryTbl.first..pkgTxnIntermediary.pkgTxnIntermediaryTbl.last loop
							 tTxnIntermediary:= tTxnIntermediary||pkgTxnIntermediary.pkgTxnIntermediaryTbl(i).EntityType||'~'||pkgTxnIntermediary.pkgTxnIntermediaryTbl(i).EntityID||',';                                           
						end loop;   
					END IF;	
                    Dbg('tTxnIntermediary'||tTxnIntermediary);				
				
				END IF;
					
				Dbg('rEFTYPE'||ipreftype);			
				Dbg('Befor TOBIDRec');					
			
				For EachTOBIDRec in c_TOB(ipFundOrGroupID) loop				
					
					tTOBID:= EachTOBIDRec.TOBID;
					pkgTxnBll_Custom.pkgTxnCustom.v_constxncustom.TOBID := tTOBID; --Added for FCIS_12.4.0.0.0$HSBCHK_R9 :: IUT Issue : Issu No :75 
					
					Dbg('Befor old TOBID');
					
					IF toldtobid IS NULL THEN
						toldtobid := EachTOBIDRec.TOBID;
					ELSIF toldtobid <> EachTOBIDRec.TOBID THEN
						Raise ttobException;
						Exit;
					END IF;
					
					Dbg('toldtobid'||toldtobid);
					Dbg('ipKeyString'||ipKeyString);	
					Dbg('ipAmountApplied'||ipAmountApplied);	
					
					Select NVL(Min(SlabFromAmount),0)
					Into tMinSlabAmount
					from   LoadTbl c, tobmaintenancedettbl_custom e, TOBMAINTENANCEHDRTBL_CUSTOM a 
					where e.Tobid = EachTOBIDRec.TOBID
					and e.LoadID = c.LoadID
					and a.Auth_stat ='A'
					and a.Tobid = e.Tobid;
					
					ttobinserted := False;
					
					Dbg('tMinSlabAmount@'||tMinSlabAmount);										
					For eachTOBRec in C_TOB_Load(tTOBID, ipFundOrGroupID) Loop
					
						Dbg('ipAmountApplied@'||ipAmountApplied);				
						
						IF ipUnitholderID IS NOT NULL THEN
						
						blnUHDealMaintained := False;
							BEGIN
								SELECT CIFNUMBER
								INTO tCIFNumber
								FROM UnitholderTbl
								WHERE UnitholderID = ipUnitHolderID
								AND Auth_stat ='A';
							EXCEPTION
								WHEN NO_DATA_FOUND THEN		
									Dbg('Inside no data found..');
									opErrorCode	:= 'I-FAIL';
									opErrorNumber	:= 20058;
									opErrorDescription := sqlerrm;
									Raise tLoadException;
								WHEN OTHERS THEN									
									opErrorCode	:= 'I-FAIL';
									opErrorNumber	:= 20058;
									opErrorDescription := sqlerrm;
									Raise tLoadException;	
							END;
							pkgTransactionDal.spGetUnitholderDealForTxns(ipUnitHolderID,
																		tCIFNumber,
																		ipFundOrGroupID,
																		'DEFGRP',
																		eachTOBRec.LoadID,
																		ipRuleEffectiveDate,
																		Null,
																		'F',
																		tUHDeal,
																		pkgError);
							IF pkgError.ErrorCode <> 'I-SUCCESS' AND pkgError.ErrorCode <> 'E-NODATA' THEN
								Raise tLoadException;
							END IF;
							IF  tUHDeal.COUNT > 0  THEN
								blnUHDealMaintained := True;
							END IF;
						END IF;	
						
						IF blnUHDealMaintained THEN
							Tempidx := 0;
							FOR l IN tUHDeal.FIRST..tUHDeal.LAST LOOP
								IF tUHDeal(l).LoadID = eachTOBRec.LoadID And tUHDeal(l).SlabNo = eachTOBRec.SlabSeqNo THEN
									Tempidx := l;
								END IF;
							END LOOP;
							IF Tempidx <> 0 THEN
								BaseReturnValue := tUHDeal(Tempidx).ReturnValue;
							ELSE
								BaseReturnValue := eachTOBRec.returnvalue;
							END IF;
						ELSE
							BaseReturnValue := eachTOBRec.returnvalue;
						END IF;
						
						Dbg('BaseReturnValue'||BaseReturnValue);						
						Dbg('Before Insertion LoadOverrideInfoTempTbl for TOB');
						Dbg('ttobinserted is false');
						Dbg('ipUseTable in here'||ipUseTbl);
						Dbg('tTOBID'||tTOBID);
						Dbg('eachTOBRec.LoadDescription'||eachTOBRec.LoadDescription);
						Dbg('eachTOBRec.LoadID'||eachTOBRec.LoadID);
						Dbg('eachTOBRec.loadcalcmethod '||eachTOBRec.loadcalcmethod );
						Dbg('pkgTransactionStructures.pkloadovdinfotemptbl.count'||pkgTransactionStructures.pkloadovdinfotemptbl.count);
						
						--FCIS_12.4.0.0.0$HSBCHK_R9 :: IUT Issue :: POOJA YADAV :: #76 STARTS
						dbg('tprojectedreturnvalue pooja check:'||tprojectedreturnvalue);
						dbg('PKGALLOCATIONSTRUCTURES.PKGUHTXNRECORD.TRANSACTIONDATE:'||PKGALLOCATIONSTRUCTURES.PKGUHTXNRECORD.TRANSACTIONDATE);
						dbg('EachTOBIDRec.TOBID:'||EachTOBIDRec.TOBID);
						dbg('eachTOBRec.LoadID:'||eachTOBRec.LoadID);
						dbg('pkgAllocationStructures.pkgUHTxnRecord.UnitsApplied:'||pkgAllocationStructures.pkgUHTxnRecord.UnitsApplied);
						dbg('PKGALLOCATIONSTRUCTURES.PKGUHTXNRECORD.AmountApplied :'||PKGALLOCATIONSTRUCTURES.PKGUHTXNRECORD.AmountApplied );
						
						SELECT RETURNVALUE--, SLABSEQNO
						INTO tprojectedreturnvalue
						FROM tobmaintenancedettbl_custom
						WHERE TOBID=EachTOBIDRec.TOBID
						AND LOADID = eachTOBRec.LoadID
						AND SLABSEQNO =(SELECT DECODE(0
										, 0, MIN(SLABSEQNO),
										MAX(SLABSEQNO)
										)
								FROM LOADDETAILSTBL
								WHERE LOADID = eachTOBRec.LoadID
								AND (PKGALLOCATIONSTRUCTURES.PKGUHTXNRECORD.TRANSACTIONDATE BETWEEN NVL(SLABFROMDATE, ('26-JUN-2018')) AND NVL(SLABTODATE, TO_DATE('1/1/2200', 'mm/dd/yyyy')))
								AND (NVL(pkgAllocationStructures.pkgUHTxnRecord.UnitsApplied,0) BETWEEN NVL(SLABFROMUNITS, 0)AND NVL(SLABTOUNITS, 9.9E+15))   
								AND (NVL(PKGALLOCATIONSTRUCTURES.PKGUHTXNRECORD.AmountApplied,0) BETWEEN NVL(SLABFROMAMOUNT, 0)AND NVL(SLABTOAMOUNT, 9.9E+18)) 
								
								--AND (PKGUHDEDUCTIONCOUNTER BETWEEN NVL(SLABFROMCOUNTER , 0) AND NVL(SLABTOCOUNTER , 9.9E+11))
								
								);
						--FCIS_12.4.0.0.0$HSBCHK_R9 :: IUT Issue :: POOJA YADAV :: #76 STARTS
						DBG('tprojectedreturnvalue CHECK:'||tprojectedreturnvalue);
						IF ipUseTable THEN	
							dbg('here 1 or');
								Insert Into LoadOverrideInfoTempTbl
								(keystring
								,loadid
								,derivedloadid
								,fundid
								,loaddescription
								,amountorpercentage
								,groupid
								,groupdescription
								,applyretvalon
								,loadindicator
								,loadpercentage
								,loadcalcmethod
								--,TOBID
								,Projectedreturnvalue
								)
							Values
								(ipKeyString
								,eachTOBRec.LoadID				   --loadid
								,Null						       --derivedloadid
								,ipFundOrGroupID				   --fundid
								,eachTOBRec.LoadDescription	       --loaddescription
								,eachTOBRec.amountorpercentage	   --amountorpercentage
								,'DEFGRP'			               --groupid
								,Null						       --groupdescription
								,NULL		   						--applyretvalon
								,'F'							   --load indidcator
								,BaseReturnValue				   --load percentage
								,eachTOBRec.loadcalcmethod         --load calculation method
								--,tTOBID                            --tob id
								,tprojectedreturnvalue
							);
						ELSE
							dbg('here 2 or');
							tcount := pkgTransactionStructures.pkloadovdinfotemptbl.count+1;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).keystring := ipKeyString;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid := eachTOBRec.LoadID;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).derivedloadid := Null;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid := ipFundOrGroupID;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loaddescription := eachTOBRec.LoadDescription;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).amountorpercentage := 'P';
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid := 'DEFGRP';
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupdescription := Null;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).applyretvalon := NULL;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadindicator := 'F';
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadcalcmethod := eachTOBRec.loadcalcmethod;
							--pkgTransactionStructures.pkloadovdinfotemptbl(tcount).TOBID := eachTOBRec.TOBID;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadpercentage := BaseReturnValue;
			  				--Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 Start on 10-Oct-2012
			    				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fromentitytype := eachTOBRec.fromentitytype;
			    				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).toentitytype := eachTOBRec.toentitytype;
			    				--Nagaraju B @IFS-ORA533-FCIS 6.5.0.22.0$HSBCHK_R23-CR-2677 End on 10-Oct-2012
							Dbg('tCount '||tCount);
							Dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid);
							Dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid);
							Dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid);
							
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).projectedreturnvalue := tprojectedreturnvalue;
						END IF;		
								
								ttobinserted := True;
											
					End Loop;
				End Loop;			
				
			END IF;		
			       
		End IF;			
			
		IF ttobinserted = FALSE THEN
		--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
		--Joseph for HSBC upgrade end
      -----FCIS_12.4.0.0.0$HSBCHK_R10.3 :: UOB SEGMENT CHANGE R10.3 ::Arkadeep :: 19-SEP-2019 :: STARTS
      IF Pkgallocationstructures.pkgUHTxnRecord.fundid is null and vAFSSPECIFIC <>0 and pkgUOBSegmentChange_custom.UOBPKFUNDID IS NOT NULL THEN
         DBG('Updating Target Fundid For UOB Segment Changes');
         Pkgallocationstructures.pkgUHTxnRecord.FundID:=pkgUOBSegmentChange_custom.UOBPKFUNDID;
      END IF;
      IF Pkgallocationstructures.pkgUHTxnRecord.UnitholderID is null and vAFSSPECIFIC <>0 and pkgUOBSegmentChange_custom.UOBPKPKUNITHOLDERID IS NOT NULL THEN
         DBG('Updating Target Unitholder ID For UOB Segment Changes');
         Pkgallocationstructures.pkgUHTxnRecord.UnitholderID:=pkgUOBSegmentChange_custom.UOBPKPKUNITHOLDERID;
      END IF;
      -----FCIS_12.4.0.0.0$HSBCHK_R10.3 :: UOB SEGMENT CHANGE R10.3 ::Arkadeep :: 19-SEP-2019 :: ends 		
			IF C_Load_Fund%IsOpen then
				Close C_Load_Fund;
			End If;
			--9NT1440 Changes For projectedreturnvalue Starts
			---Pranath @HSBC\UAT Testing Post R11 Starts
			IF Pkgallocationstructures.Pkguhtxnrecord.Communicationmode ='SW' AND Pkgallocationstructures.Pkguhtxnrecord.Unitholderid IS NOT NULL THEN
			 DBG('Comming Inside Defaulting Code For Swift Call-->');
				SELECT  COUNT(1)
				INTO tInterMedCount
				FROM    TxnIntermediaryTempTbl
				WHERE   KeyString   = ipKeyString;
				
				
				IF tInterMedCount = 0 THEN
					SELECT Auth_stat
					INTO tUHAuthRejectStatus
					FROM UnitholderTbl
					WHERE UnitholderID = Pkgallocationstructures.Pkguhtxnrecord.Unitholderid
					AND ROWNUM < 2
					ORDER BY Auth_stat;
					
					Dbg('tUHAuthRejectStatus'||tUHAuthRejectStatus);
					pkgTxnIntermediary.spGetDefaultTxnIntermediaries(
											ipKeyString,
											0,
											Pkgallocationstructures.Pkguhtxnrecord.Unitholderid,
											tAgentCode,
											tBranchCode,
											1, --no insert into table
											'Y', --commit flag,
											ipFundOrGroupID,
											ipTransactionType,
											tModuleID,
											ipRuleEffectiveDate,
											pkgError.ErrorCode,
											pkgError.ErrorNumber,
											pkgError.Description
											,tUHAuthRejectStatus
                                            );
                    IF pkgError.ErrorCode <> 'I-SUCCESS' THEN
                        DBG('Failed in defaulting for Swift');
                    END IF;					
				END IF;
				SELECT  COUNT(1)
				INTO tInterMedCount
				FROM    TxnIntermediaryTempTbl
				WHERE   KeyString   = ipKeyString
				AND     EntityType  in ('A','N');
				dbg('Post Defaulting Call Count-->'||tInterMedCount);
			END IF;
			---Pranath @HSBC\UAT Testing Post R11 Ends
			
			
			Dbg(' Bfore Calling pkgInitLoadVar.SfPopulateLoad' );
			IF NOT pkgInitLoadVar.SfPopulateLoad (ipKeyString,
											  ipTransactionType,
											  Pkgallocationstructures.pkgUHTxnRecord.FundID,
											  ipKeyString,
											  Pkgallocationstructures.pkgUHTxnRecord.UnitholderID,
											  ipRefType,
											  -----FCIS_12.4.0.0.0$HSBCHK_R10.3 :: UOB SEGMENT CHANGE R10.3 ::Arkadeep :: 19-SEP-2019 :: STARTS
											  tModuleID--pkgGlobal.ModuleID
											  -----FCIS_12.4.0.0.0$HSBCHK_R10.3 :: UOB SEGMENT CHANGE R10.3 ::Arkadeep :: 19-SEP-2019 :: ends
											  ,NVL(Pkgallocationstructures.pkgUHTxnRecord.LoadRefType,ipRefType) --FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban
											  ) Then
						   opErrorCode  := 'I-FAIL';
						   opErrorNumber    := 20058;
						   opErrorDescription := sqlerrm;
						   Return;
			End If;
			--9NT1440 Changes For projectedreturnvalue Ends
			Dbg(' ipRefType '||ipRefType);
			Dbg(' ipRuleEffectiveDate'||ipRuleEffectiveDate);
			Dbg( '  ipFundOrGroupID'||ipFundOrGroupID);
			--FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban starts
			--  For eachRec in C_Load_Fund(ipFundOrGroupID,ipTransactionType,ipRefType) Loop
			For eachRec in C_Load_Fund(ipFundOrGroupID,ipTransactionType,NVL(Pkgallocationstructures.pkgUHTxnRecord.LoadRefType,ipRefType)) Loop
			--FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban ends
			--9NT1440 Changes For projectedreturnvalue Starts
   
				--FCIS_12.1.0_IQA_SFR_21260323 starts
				BEGIN
					SELECT fromentitytype, toentitytype
					INTO l_fromentity, l_toentity
					FROM fundloadtbl
					WHERE FundID = eachRec.FundID
					AND loadid = eachRec.LoadID
					--Thulasiram.s - onsite fix - 23-mar-2020 - Start
					AND transactiontype = ipTransactionType
					AND reftype = NVL(Pkgallocationstructures.pkgUHTxnRecord.LoadRefType,ipRefType)
					--Thulasiram.s - onsite fix - 23-mar-2020 - end
					AND ruleeffectivedate = (Select MAX(b.RuleEffectivedate)
											from FundDemographicsTbl b
											Where b.FundID=eachRec.FundID
											and b.RuleEffectiveDate <= ipRuleEffectiveDate
											AND Record_Stat ='O' AND ONCE_AUTH='Y'
											)--FCIS_12.1.0_ITR1_SFRNUM_21415366
					AND rownum = 1;
					DBG('l_fromentity---->'||l_fromentity||'eachRec.FundID-->'||eachRec.FundID||'eachRec.LoadID--->'||eachRec.LoadID);
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						dbg('No data Found');
					WHEN OTHERS THEN
						dbg('Inside exception..'||SQLERRM);
				END;
				--FCIS_12.1.0_IQA_SFR_21260323 ends
				Dbg('Inside for loop Bfore Calling pkgInitLoadVar.SfPopulateLoad for projectedreturnvalue ' );
				DBG('eachRec.LoadID-->'||eachRec.LoadID);
				IF NOT PkgInitLoadVar.SFGetRetrnValue(eachRec.LoadID,
													eachRec.FundID,
													tprojectedreturnvalue
													--Kernel 12.4.0.4.1 Patchset 05-Mar-2018 Changes Start
													,TSLABSEQNO
													--Kernel 12.4.0.4.1 Patchset 05-Mar-2018 Changes End
													) then
					Dbg('failed SFGetRetrnValue Returned False');
					opErrorCode   := 'I-FAIL';
					opErrorNumber := 20058;
					opErrorDescription := sqlerrm;
					RETURN;
				END IF;
				--9NT1440 Changes For projectedreturnvalue Ends
				--Sathiss::GDTA-6722::08-Jul-2024::Start
				tProjectedReturnValue := REPLACE (tProjectedReturnValue,'*','');
				Dbg ('tProjectedReturnValue : ' || tProjectedReturnValue);
				--Sathiss::GDTA-6722::08-Jul-2024::End
				IF ipUseTable THEN
					Dbg('Before Insertion LoadOverrideInfoTempTbl');
					Insert Into LoadOverrideInfoTempTbl
						(keystring
						,loadid
						,derivedloadid
						,fundid
						,loaddescription
						,amountorpercentage
						,groupid
						,groupdescription
						,applyretvalon
						,loadindicator
						,loadcalcmethod
						,projectedreturnvalue --9NT1440 Changes For projectedreturnvalue
						)
					Values
						(ipKeyString
						,eachRec.LoadID				--loadid
						,Null						--derivedloadid
						,eachRec.FundID				--fundid
						,eachRec.LoadDescription	--loaddescription
						,eachRec.amountorpercentage	--amountorpercentage
						,eachRec.GroupID			--groupid
						,Null						--groupdescription
						,eachRec.ApplyRetValOn		--applyretvalon
						,'F'
						,eachrec.loadcalcmethod
						,tprojectedreturnvalue --9NT1440 Changes For projectedreturnvalue
						);
				ELSE

					tcount := pkgTransactionStructures.pkloadovdinfotemptbl.count+1;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).keystring := ipKeyString;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid := eachRec.LoadID;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).derivedloadid := Null;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid := eachRec.FundID;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loaddescription := eachRec.LoadDescription;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).amountorpercentage := eachRec.amountorpercentage;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid := eachRec.GroupID;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupdescription := Null;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).applyretvalon := eachRec.ApplyRetValOn;
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadindicator := 'F';
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadcalcmethod := eachrec.loadcalcmethod;
					Dbg(' Bfore assignin THE VALUE FOR projectedreturnvalue'||tprojectedreturnvalue);
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).projectedreturnvalue := tprojectedreturnvalue; --9NT1440 Changes For projectedreturnvalue
					-- FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override starts
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fromentitytype := l_fromentity; --FCIS_12.1.0_IQA_SFR_21260323
					pkgTransactionStructures.pkloadovdinfotemptbl(tcount).toentitytype := l_toentity;  --FCIS_12.1.0_IQA_SFR_21260323
					--FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override ends
					--Pranath UAT/640 RETRO WITH KERNEL  12-JUL-2019 STARTS
					PKGTRANSACTIONSTRUCTURES.PKLOADOVDINFOTEMPTBL(TCOUNT).TRANSACTIONTYPE := EACHREC.TRANSACTIONTYPE; 
					PKGTRANSACTIONSTRUCTURES.PKLOADOVDINFOTEMPTBL(TCOUNT).REFTYPE := EACHREC.REFTYPE;
					--Pranath UAT/640 RETRO WITH KERNEL  12-JUL-2019 ENDS
					Dbg('tCount '||tCount);
					Dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid);
					Dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid);
					Dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid);
				END IF;--ipUseTable
				l_fromentity :=''; --FCIS_12.1.0_IQA_SFR_21260323
				l_toentity   :=''; --FCIS_12.1.0_IQA_SFR_21260323
			End Loop;
			Dbg('Before Calling sfinsertderivedload');
			if not sfinsertderivedload (ipFundOrGroupID) then
				Dbg('Failed in Calling sfinsertderivedload');
				RAISE tLoadException;
			end if;

			/* In case of Switch transaction */
			If ipToFundID is Not Null Then
				Dbg('ipToFundID is :'||ipToFundID);
				Dbg('ipRefType'||ipRefType);
				--If ipRefType <> 'PS' Then
				--FCIS_14.4.0.0.0$HSBCUKTA_R18 :: 14.4-Upgrade :: Aditi Sisodia :: 29-Sep-2020 :: Starts
				--If ipRefType not in ('PS','BB') Then --FCIS_12.0.4 - RDR Retro changes <Legacy change> - Nandhakumar Vemban
				If ipRefType not in ('PS','BB','TS') Then
				--FCIS_14.4.0.0.0$HSBCUKTA_R18 :: 14.4-Upgrade :: Aditi Sisodia :: 29-Sep-2020 :: Ends
					IF C_Load_Fund%IsOpen then
						Close C_Load_Fund;
					End If;
					dbg('ipKeystring   '||ipKeystring);
					--18021312 - SWITCH-IN LOAD OVERRIDE DETAILS NOT AVAILABLE.
					--PID-FCIS_12.0.3_PLAN01_ITR1_SFR_18349948 Starts
					--9NT1588_FCIS 12.0.4_SUPP_ C#20261339 B#18422641 Starts
					dbg('Pkgallocationstructures.pkgUHTxnRecord.TransactionDate...'||Pkgallocationstructures.pkgUHTxnRecord.TransactionDate);
					IF Pkgallocationstructures.pkgAllocSwitchToFndRulesRecord.RuleEffectiveDate IS NULL THEN
					--9NT1588_FCIS 12.0.4_SUPP_ C#20261339 B#18422641 - Ends
						BEGIN
							SELECT MAX(RuleEffectiveDate)
							INTO Pkgallocationstructures.pkgAllocSwitchToFndRulesRecord.RuleEffectiveDate
							FROM FundDemographicsTbl
							--9NT1588_FCIS 12.0.4_SUPP_ C#20261339 B#18422641 - Starts
							/*WHERE FundID = ipToFundID AND LATESTRULE <> 0 AND
							AUTH_STAT = 'A'
							GROUP BY FundBaseCurrency;*/
							WHERE FundID = ipToFundID AND RuleEffectiveDate <= Pkgallocationstructures.pkgUHTxnRecord.TransactionDate AND
							ONCE_AUTH='Y' AND RECORD_STAT='O';
							--9NT1588_FCIS 12.0.4_SUPP_ C#20261339 B#18422641 - Ends
							Dbg('RuleEffectiveDate : ' ||
							Pkgallocationstructures.pkgAllocSwitchToFndRulesRecord.RuleEffectiveDate);
						EXCEPTION
							WHEN NO_DATA_FOUND THEN
							Dbg('Inside when no data found of pkgAllocSwitchToFndRulesRecord.RuleEffectiveDate..');
							Pkgallocationstructures.pkgAllocSwitchToFndRulesRecord.RuleEffectiveDate := NULL;
							WHEN OTHERS THEN
							Dbg('Inside Others of pkgAllocSwitchToFndRulesRecord.RuleEffectiveDate..');
							Pkgallocationstructures.pkgAllocSwitchToFndRulesRecord.RuleEffectiveDate := NULL;
						END;
					--PID-FCIS_12.0.3_PLAN01_ITR1_SFR_18349948 Ends
					END IF;--9NT1588_FCIS 12.0.4_SUPP_ C#20261339 B#18422641
					dbg('54...Pkgallocationstructures.pkgUHTxnRecord.TxnCategory..'||Pkgallocationstructures.pkgUHTxnRecord.TxnCategory);
					--FCIS12.0.4_SFR#19420343 Starts
					If Not fnGetLoadRefType(
                                            ipToFundID,
                                            Pkgallocationstructures.pkgUHTxnRecord.UnitholderID,
                                            '54',
                                            '54',
                                            Pkgallocationstructures.pkgUHTxnRecord.TxnCategory,
                                            ipLoadRefType ) THEN
                                            dbg('Load Reftype Not defaulted');
					End If;
					--FCIS12.0.4_SFR#19420343 Ends
					IF NOT pkgInitLoadVar.SfPopulateLoad (ipKeyString,
														  '54',
														  ipToFundID,
														  ipKeyString,
														  Pkgallocationstructures.pkgUHTxnRecord.UnitholderID,
														  '54',
														  pkgGlobal.ModuleID
														  --,NVL(Pkgallocationstructures.pkgUHTxnRecord.LoadRefType,ipRefType)) Then--FCIS_12.0.4 - RDR Retro changes --FCIS12.0.4_SFR#19420343
														  ,NVL(ipLoadRefType,ipRefType)) Then--FCIS12.0.4_SFR#19420343
						opErrorCode  := 'I-FAIL';
						opErrorNumber    := 20058;
						opErrorDescription := sqlerrm;
						Return;
					End If;
					--18021312 - SWITCH-IN LOAD OVERRIDE DETAILS NOT AVAILABLE.

					--FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban starts
					--For eachRec in C_Load_Fund(ipToFundID,'54','54') Loop
					For eachRec in C_Load_Fund(ipToFundID,'54',iploadRefType) Loop
					--FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban ends
						--FCIS_12.1.0_IQA_SFR_21260323 starts
						BEGIN
							SELECT fromentitytype, toentitytype
							INTO l_fromentity, l_toentity
							FROM fundloadtbl
							WHERE FundID = eachRec.FundID
							AND loadid = eachRec.LoadID
							AND ruleeffectivedate = (Select MAX(b.RuleEffectivedate)
													from FundDemographicsTbl b
													Where b.FundID=eachRec.FundID
													and b.RuleEffectiveDate <= ipRuleEffectiveDate
													AND Record_Stat ='O' AND ONCE_AUTH='Y'
													)--FCIS_12.1.0_ITR1_SFRNUM_21415366
							AND rownum = 1;
						EXCEPTION
						   WHEN NO_DATA_FOUND THEN
							 dbg('No data Found');
						   WHEN OTHERS THEN
							 dbg('Inside exception..'||SQLERRM);
						END;
						--FCIS_12.1.0_IQA_SFR_21260323 ends
						IF NOT PkgInitLoadVar.SFGetRetrnValue(eachRec.LoadID,
															eachRec.FundID,
															tprojectedreturnvalue
															--Kernel 12.4.0.4.1 Patchset 05-Mar-2018 Changes Start
															,TSLABSEQNO
															--Kernel 12.4.0.4.1 Patchset 05-Mar-2018 Changes End
															) then
							opErrorCode   := 'I-FAIL';
							opErrorNumber := 20058;
							opErrorDescription := sqlerrm;
							RETURN;
						END IF;
						--Sathiss::GDTA-6722::08-Jul-2024::Start
						tProjectedReturnValue := REPLACE (tProjectedReturnValue,'*','');
						Dbg ('tProjectedReturnValue : ' || tProjectedReturnValue);
						--Sathiss::GDTA-6722::08-Jul-2024::End
						IF ipUseTable THEN

							Insert Into LoadOverrideInfoTempTbl
								(keystring
								,loadid
								,derivedloadid
								,fundid
								,loaddescription
								,amountorpercentage
								,groupid
								,groupdescription
								,applyretvalon
								,loadindicator
								,loadcalcmethod
								,projectedreturnvalue  --9NT1440 Changes For projectedreturnvalue
								)
							Values
								(ipKeyString
								,eachRec.LoadID				--loadid
								,Null						--derivedloadid
								,eachRec.FundID				--fundid
								,eachRec.LoadDescription	--loaddescription
								,eachRec.amountorpercentage	--amountorpercentage
								,eachRec.GroupID			--groupid
								,Null						--groupdescription
								,eachRec.ApplyRetValOn		--applyretvalon
								,'F'
								,eachrec.loadcalcmethod
								,tprojectedreturnvalue  --9NT1440 Changes For projectedreturnvalue
								);

						ELSE
							tcount := pkgTransactionStructures.pkloadovdinfotemptbl.count+1;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).keystring := ipKeyString;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid := eachRec.LoadID;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).derivedloadid := Null;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid := eachRec.FundID;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loaddescription := eachRec.LoadDescription;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).amountorpercentage := eachRec.amountorpercentage;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid := eachRec.GroupID;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupdescription := Null;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).applyretvalon := eachRec.ApplyRetValOn;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadindicator := 'F';
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadcalcmethod := eachrec.loadcalcmethod;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).projectedreturnvalue := tprojectedreturnvalue;
							--FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override starts
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fromentitytype := l_fromentity;--FCIS_12.1.0_IQA_SFR_21260323
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).toentitytype := l_toentity;--FCIS_12.1.0_IQA_SFR_21260323
							--FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override ends
							--Pranath UAT/640 RETRO WITH KERNEL  12-JUL-2019 STARTS
							PKGTRANSACTIONSTRUCTURES.PKLOADOVDINFOTEMPTBL(TCOUNT).TRANSACTIONTYPE := EACHREC.TRANSACTIONTYPE; 
							PKGTRANSACTIONSTRUCTURES.PKLOADOVDINFOTEMPTBL(TCOUNT).REFTYPE := EACHREC.REFTYPE;
							--Pranath UAT/640 RETRO WITH KERNEL  12-JUL-2019 ENDS
						END IF;--ipUseTable
						l_fromentity :=''; --FCIS_12.1.0_IQA_SFR_21260323
						l_toentity   :=''; --FCIS_12.1.0_IQA_SFR_21260323
					End Loop;

					if not sfinsertderivedload (ipToFundID) then
						dbg('Error in calling sfInsertderivedLoad');
						RAISE tLoadException;
					end if;
					
				Else

					t_amount_applied := pkgAllocationStructures.pkgUHTxnRecord.AmountApplied;
					IF pkgAllocationStructures.pkgUHTxnRecord.TransactionMode IN ( 'P' ,'U') THEN
						Begin
							SELECT DECLAREDNAV INTO tDeclaredNAV
							FROM Fundpricehdrtbl c
							WHERE fundid = Pkgallocationstructures.pkgUHTxnRecord.FundID  AND c.latestprice <> 0
							AND c.auth_stat = 'A';
						Exception
							WHEN NO_DATA_FOUND THEN
							BEGIN
								SELECT PARVALUE INTO tDeclaredNAV FROM SHARESCHARACTERISTICSTBL WHERE FUNDID = Pkgallocationstructures.pkgUHTxnRecord.FundID
								--AND AUTH_STAT='A'
								AND RULEEFFECTIVEDATE = (SELECT MAX(RULEEFFECTIVEDATE) FROM FUNDDEMOGRAPHICSTBL
								WHERE FUNDID = Pkgallocationstructures.pkgUHTxnRecord.FundID
								--AND AUTH_STAT = 'A'
								AND RECORD_STAT='O'
								AND ONCE_AUTH ='Y'
								AND LATESTRULE <> 0);
							EXCEPTION
								WHEN NO_DATA_FOUND THEN
								   opErrorCode        := 'E-NODATAFOUND';
								   opErrorNumber      := 22999;
								   opErrorDescription := 'No Data Found';
								   dbg(' No Fund Price E-NODATAFOUND');
								   RETURN ;
								WHEN OTHERS THEN
								   opErrorCode          :=  'E-SQLERR';
								   opErrorDescription   :=  SubStr(SQLERRM,1,255);
								   opErrorNumber      :=  20058 ;
								   dbg(' No Fund Price E-NODATAFOUND');
								   RETURN ;
							END;
							When OTHERS Then
							   opErrorCode          :=  'E-SQLERR';
							   opErrorDescription   :=  SubStr(SQLERRM,1,255);
							   opErrorNumber      :=  20058 ;
							   dbg(' No Fund Price E-NODATAFOUND');
							   RETURN ;
						End;
                    END IF;
                    
					IF pkgAllocationStructures.pkgUHTxnRecord.TransactionMode =  'P'    THEN

						--9NT1588 - FCIS 12.0.1_SUPPORT - SFR#17408246 - CNSL - OASIS - Starts
						BEGIN
						DBG('before selecting the unitbalance');
						--9NT1588 - FCIS 12.0.1_SUPPORT - SFR#17408246 - CNSL - OASIS - Ends
						SELECT unitbalance INTO tUnitBalance  FROM unitholderfundtbl
						WHERE unitholderid = Pkgallocationstructures.pkgUHTxnRecord.UnitholderID
						AND fundid = Pkgallocationstructures.pkgUHTxnRecord.FundID
						--9NT1588 - FCIS 12.0.1_SUPPORT - SFR#17408246 - CNSL - OASIS - Starts
						AND productid = NVL(pkgAllocationStructures.pkgUHTxnRecord.Productid,'UT')
						AND policynumber =NVL(pkgAllocationStructures.pkgUHTxnRecord.policynumber,'UT');
						dbg('tUnitBalance after select'||tUnitBalance);
						EXCEPTION
						WHEN NO_DATA_FOUND THEN
							DBG('Inside no data found exception');
							tUnitBalance := 0;
						END;
						DBG('tUnitBalance final'||tUnitBalance);
						--9NT1588 - FCIS 12.0.1_SUPPORT - SFR#17408246 - CNSL - OASIS - Ends
					    t_amount_applied := ((tUnitBalance * pkgAllocationStructures.pkgUHTxnRecord.PercentApplied )/100) * tDeclaredNAV ;
					    t_units_applied  := ((tUnitBalance * pkgAllocationStructures.pkgUHTxnRecord.PercentApplied )/100);

                    ELSIF pkgAllocationStructures.pkgUHTxnRecord.TransactionMode =  'U'    THEN
						t_amount_applied :=   pkgAllocationStructures.pkgUHTxnRecord.UnitsApplied  * tDeclaredNAV;
						t_units_applied  :=    pkgAllocationStructures.pkgUHTxnRecord.UnitsApplied ;
                    END IF;

					BEGIN
						SELECT fundbasecurrency INTO g_SwitchToFBC
						FROM funddemographicstbl
						WHERE  fundid = ipToFundID
						AND Auth_Stat = 'A' AND  LatestRule <>0;
					END;
					dbg(' Amount Applied '||t_amount_applied);
					dbg(' Subscriptin Leg FundBase Currency '||g_SwitchToFBC);
					dbg('TransactionCurrency '||pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency );
					
					Dbg('tSourceCode--->'||tSourceCode);
					Dbg('PKGINITLOADVAR.GSOURCECODE--->'||PKGINITLOADVAR.GSOURCECODE);
					
					--Kernel Fix 12.4.0.3.12 Retro 20-Feb-2018 Changes Start
					TSOURCECODE := PKGINITLOADVAR.GSOURCECODE;
					--Kernel Fix 12.4.0.3.12 Retro 20-Feb-2018 Changes End
					
					---Pranath HSBC UAT/640 16-JUL-2019 Starts
					dbg('Check For IFDS Source Code and Skipping Exchange Rate calculation');
					BEGIN
					    -- TAO J2EE :: Megha :: SubTA_GlobalOrder :: 18-Jul-2024 :: starts
						/*SELECT PARAMVALUE 
						INTO tIFDScheck
						FROM	PARAMSTBL 
						WHERE PARAMCODE = 'IFDSFXSOURCE'
						AND PARAMLANGUAGE = (SELECT DEFAULTLANGUAGE
											 FROM  DEFAULTSTBL
											 WHERE FPKEY = PKGGLOBAL.MODULEID);*/
						SELECT PARAMTEXT 
						INTO tIFDScheck
						FROM PARAMSTBL 
						WHERE PARAMCODE = 'GOFXSOURCE'
						AND PARAMLANGUAGE = (SELECT DEFAULTLANGUAGE FROM  DEFAULTSTBL WHERE FPKEY = PKGGLOBAL.MODULEID)
						AND PARAMVALUE=(SELECT InstalledEntityID FROM FCISInstalledEntityTbl);											 
						-- TAO J2EE :: Megha :: SubTA_GlobalOrder :: 18-Jul-2024 :: Ends					 
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
						tIFDScheck := NULL;
						WHEN OTHERS THEN
						tIFDScheck := NULL;
					END;
					---Pranath HSBC UAT/640 16-JUL-2019 Ends
					---Pranath HSBC UAT/640 16-JUL-2019 Starts
					IF pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency <> g_SwitchToFBC AND NVL(tIFDScheck,'~') <> PKGINITLOADVAR.GSOURCECODE  THEN
					---Pranath HSBC UAT/640 16-JUL-2019 Ends
						dbg('-- TBC and Subscription Leg FBC is Different');						
						pkgMccy.spcalcexchamt(pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency ,  -- ipstrFromCurrency,
						g_SwitchToFBC, --ipstrToCurrency,
						--Joseph added from kernel changes on 9-sept-2016 - 24397229 start
						--tSourceCode,
						PKGINITLOADVAR.GSOURCECODE,
						--Joseph added from kernel changes on 9-sept-2016 - 24397229 end
						t_amount_applied,
						TRUE,
						pkgAllocationStructures.pkgUHTxnRecord.TransactionDate,
						pkgAllocationStructures.pkgAppDate,
						'M',
						pkgAllocationStructures.pkgKeyString,
						'SYSTEM',
						tnumExchangeRate,
						t_amount_applied,
						tnumEuroEquivalent,
						tstrRateType,
						tstrBuySRCSerialNo,
						tstrSellSRCSerialNo,
						tstrDerivedSRCSerialNo,
						opErrorCode,
						opErrorNumber,
						opErrorDescription,
						opProcedureName,
						pkgAllocationStructures.pkgUHTxnRecord.TransactionDate,
						pkgAllocationStructures.pkgUHTxnRecord.TransactionDate,
						--pkgAllocationStructures.pkgUHTxnRecord.EffectiveDate, -- pkgAllocationStructures.pkgUHTxnRecord.EffectiveDate,
						--pkgAllocationStructures.pkgUHTxnRecord.DealDate, --pkgAllocationStructures.pkgUHTxnRecord.DealDate,
						1--'P' --FCIS_12.0.4 - RDR Retro < ITR1 - SFR 17164482 > - S.ChandraMohan
						);
						IF opErrorCode  <> 'I-SUCCESS' THEN
							opErrorCode  := 'I-SUCCESS';
							t_amount_applied := NULL;
							dbg(' Exchange Rate Calculation Failed for PS Subscription Leg');
						End If;
						pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency := g_SwitchToFBC;
						--FCIS_14.4.0.0.0$HSBCMINT :: GLOBALTA-17772 :: Manish Agrawal :: 02-Nov-2022 :: Starts 
						pkgCustomUtils_Custom.spCmnCheckClientCtryAMC('BSHKSPECIFIC',tAMCID,pkBSHKSPECIFIC);
						DBG('pkBSHKSPECIFIC '||pkBSHKSPECIFIC);
						DBG('123 tAMCID '||tAMCID);						
						DBG('123 g_SwitchToFBC '||tAMCID);						
						IF pkBSHKSPECIFIC = 0 THEN
							BEGIN
								SELECT fundbasecurrency 
								INTO pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency
								FROM funddemographicstbl
								WHERE  fundid = ipFundOrGroupID
								AND Auth_Stat = 'A' AND  LatestRule <>0;
							EXCEPTION
								WHEN NO_DATA_FOUND THEN	
									DBG('FAiled in getin FBCfor switchout 1');
								WHEN OTHERS THEN
									DBG('FAiled in getin FBCfor switchout 2'||SUBSTR(SQLERRM,1,200));
							END;
							DBG('456 pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency '||pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency);
						END IF;
						--FCIS_14.4.0.0.0$HSBCMINT :: GLOBALTA-17772 :: Manish Agrawal :: 02-Nov-2022 :: Ends
					END IF;

					pkgAllocationStructures.pkgUHTxnRecord.AmountApplied := t_amount_applied;
					pkgAllocationStructures.pkgUHTxnRecord.TransactionMode :='A';
					pkgAllocationStructures.pkgUHTxnRecord.GrossOrNet :='G';
					pkgAllocationStructures.pkgUHTxnRecord.transactiontype := '02';
					pkgAllocationStructures.pkgUHTxnRecord.TransactionSubType := '1';

					dbg(' Before Itialise pkgInitLoadVar.spInitialize  for  '||ipToFundID);
					--FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban starts
					If Not fnGetLoadRefType(
										ipToFundID,
										Pkgallocationstructures.pkgUHTxnRecord.UnitholderID,
										'02',
										ipRefType,
										Pkgallocationstructures.pkgUHTxnRecord.TxnCategory,
										ipLoadRefType ) THEN
										dbg('Load Reftype Not defaulted');
					End If; --FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban ends
					If Not pkgInitLoadVar.spInitialize(  ipToFundID,
														null,
														Pkgallocationstructures.pkgUHTxnRecord.UnitholderID ,
														Pkgallocationstructures.pkgUHTxnRecord.BranchCode,
														Pkgallocationstructures.pkgUHTxnRecord.AgentCode,
														pkgAllocationStructures.pkgUHTxnRecord.PRODUCTID,
														pkgAllocationStructures.pkgUHTxnRecord.Transactiondate,
														pkgAllocationStructures.pkgUHTxnRecord.transactiontype,
														pkgAllocationStructures.pkgUHTxnRecord.TransactionMode ,
														pkgAllocationStructures.pkgUHTxnRecord.CommunicationMode,
														pkgAllocationStructures.pkgUHTxnRecord.GrossOrNet ,
														pkgAllocationStructures.pkgUHTxnRecord.TransactionSubType,
														pkgGlobal.ModuleId,
														pkgAllocationStructures.pkgUHTxnRecord.AmountApplied,
														NULL,
														NULL,
														pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency,
														pkgAllocationStructures.pkgUHTxnRecord.Transactiondate,
														pkgAllocationStructures.pkgUHTxnRecord.Transactiondate,
														--pkgAllocationStructures.pkgUHTxnRecord.EffectiveDate,
														--pkgAllocationStructures.pkgUHTxnRecord.DealDate,
														pkgGlobal.AppDate,
														pkgAllocationStructures.pkgKeyString,
														--'PS'
														ipRefType  --FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban
														,opErrorCode
														,opErrorDescription
														,opErrorNumber
														--Prakash@JFAM2.0 - ITR2 - SCF#147 - 16/03/2009 - Start
														,pkgAllocationStructures.pkgUHTxnRecord.ReferenceNumber
														,pkgAllocationStructures.pkgUHTxnRecord.PolicyNumber --FCIS_12.0.4 - RDR Retro changes
														--Prakash@JFAM2.0 - ITR2 - SCF#147 - 16/03/2009 - End
														,NVL(ipLoadRefType,ipRefType) --FCIS_12.0.4 - RDR Retro < ITR1 - SFR 17037759 > - Saravanan.C
														--Tarun@HSBC 12.4.0.7.2 Changes Retro 19-Nov-2018 Start
														,Null
														,Null
														--Tarun@HSBC 12.4.0.7.2 Changes Retro 19-Nov-2018 End														
														) Then
						dbg(' pkgInitLoadVar.spInitialize FAILED for '||ipToFundID);
						RETURN ;
					End if;
					--FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban starts
					--pkgAllocationStructures.pkgUHTxnRecord.RefType := 'PS';
					pkgAllocationStructures.pkgUHTxnRecord.RefType := ipRefType;
					--FCIS_12.0.4 - RDR Retro changes <UT transaction Changes> - Nandhakumar Vemban ends
					If not pkgInitLoadVar.SfPopulateLoad (ipKeyString,
												  '02',
												  ipToFundID,
												  ipKeyString,
												  Pkgallocationstructures.pkgUHTxnRecord.UnitholderID,
												  --'PS',
												  ipRefType, --FCIS_12.0.4 - RDR Retro changes
												  pkgGlobal.ModuleID
												  ,NVL(ipLoadRefType,ipRefType)) Then  --FCIS_12.0.4 - RDR Retro < ITR1 - SFR 17037759 > - Saravanan.C
							   opErrorCode  := 'I-FAIL';
							   opErrorNumber    := 20058;
							   opErrorDescription := sqlerrm;
							   Return;
					End If;
					begin
						select Count(*) into tCount1 from TxnLoadsTempTbl;
						dbg('TxnLoadsTempTbl Count 1' || tCount1);
					Exception
						 When NO_DATA_FOUND Then
						 dbg('no data in TxnLoadsTempTbl');
					End;

					IF C_Load_Fund%IsOpen then
						Close C_Load_Fund;
					End If;

					dbg('ipKeyString'||ipKeyString);
					dbg('ipRefType'||ipRefType);
					---Pranath HSBC UAT/640 16-JUL-2019 Starts
					tSubFundID := NULL;
					---Pranath HSBC UAT/640 16-JUL-2019 Ends
					For eachRec in c_Load_Fund_PS(ipKeyString,'02',nvl(ipLoadRefType,ipRefType)) Loop--FCIS12.0.4_SFR#19420343
						DBG('Inside Pseudo switch Loop');
						tprojectedreturnvalue := '0';
                        if not PkgInitLoadVar.SFGetRetrnValue(eachRec.LoadID,
                                    eachRec.FundID,
                                    tprojectedreturnvalue
                                    --Kernel 12.4.0.4.1 Patchset 05-Mar-2018 Changes Start
                                    ,TSLABSEQNO
                                    --Kernel 12.4.0.4.1 Patchset 05-Mar-2018 Changes End
                                    ) then
                                    opErrorCode   := 'I-FAIL';
                                    opErrorNumber := 20058;
                                    opErrorDescription := sqlerrm;
                                      Return;
                        End If;
						--Sathiss::GDTA-6722::08-Jul-2024::Start
						tProjectedReturnValue := REPLACE (tProjectedReturnValue,'*','');
						Dbg ('tProjectedReturnValue : ' || tProjectedReturnValue);
						--Sathiss::GDTA-6722::08-Jul-2024::End
						--FCIS_12.1.0_ITR1_SFRNUM_21415366 starts
                        BEGIN
                            SELECT fromentitytype, toentitytype
                            INTO l_fromentity, l_toentity
                            FROM fundloadtbl
                            WHERE FundID = eachRec.FundID
                            AND loadid = eachRec.LoadID
                            AND ruleeffectivedate = (Select MAX(b.RuleEffectivedate)
												  from FundDemographicsTbl b
												  Where b.FundID=eachRec.FundID
												  and b.RuleEffectiveDate <= ipRuleEffectiveDate
												  AND Record_Stat ='O' AND ONCE_AUTH='Y'
												  )
                            AND rownum = 1;
                        EXCEPTION
						   WHEN NO_DATA_FOUND THEN
                             dbg('No data Found');
                           WHEN OTHERS THEN
                             dbg('Inside exception..'||SQLERRM);
                        END;
						--FCIS_12.1.0_ITR1_SFRNUM_21415366 ends                          
						IF ipUseTable THEN
							Insert Into LoadOverrideInfoTempTbl
							  (keystring
							  ,loadid
							  ,derivedloadid
							  ,fundid
							  ,loaddescription
							  ,amountorpercentage
							  ,groupid
							  ,groupdescription
							  ,applyretvalon
							  ,loadindicator
							  ,loadcalcmethod
							  ,projectedreturnvalue
							  )
							  Values
							  (ipKeyString
							  ,eachRec.LoadID             --loadid
							  ,Null                       --derivedloadid
							  ,eachRec.FundID             --fundid
							  ,eachRec.LoadDescription    --loaddescription
							  ,eachRec.amountorpercentage --amountorpercentage
							  ,eachRec.GroupID            --groupid
							  ,Null                       --groupdescription
							  ,eachRec.ApplyRetValOn      --applyretvalon
							  ,'F'
							  ,eachrec.loadcalcmethod
							  ,tprojectedreturnvalue
							  );

                        ELSE

							tcount := pkgTransactionStructures.pkloadovdinfotemptbl.count+1;
							dbg('inside the 02 PS loop for the count  '||tcount);
							dbg('inside the 02 PS loop loadid    '||eachRec.LoadID);
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).keystring := ipKeyString;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid := eachRec.LoadID;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).derivedloadid := Null;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid := eachRec.FundID;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loaddescription := eachRec.LoadDescription;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).amountorpercentage := eachRec.amountorpercentage;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid := eachRec.GroupID;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupdescription := Null;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).applyretvalon := eachRec.ApplyRetValOn;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadindicator := 'F';
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadcalcmethod := eachrec.loadcalcmethod;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).projectedreturnvalue := tprojectedreturnvalue;
							--FCIS_12.1.0_ITR1_SFRNUM_21415366 starts
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fromentitytype := l_fromentity;
							pkgTransactionStructures.pkloadovdinfotemptbl(tcount).toentitytype := l_toentity;                               
							--FCIS_12.1.0_ITR1_SFRNUM_21415366 ends
							--pkgTransactionStructures.pkloadovdinfotemptbl(tcount).REFTYPE := 'PS';
							--Pranath UAT/640 RETRO WITH KERNEL  12-JUL-2019 STARTS
							tSubFundID := pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid;
							PKGTRANSACTIONSTRUCTURES.PKLOADOVDINFOTEMPTBL(TCOUNT).TRANSACTIONTYPE := '02'; 
							PKGTRANSACTIONSTRUCTURES.PKLOADOVDINFOTEMPTBL(TCOUNT).REFTYPE := EACHREC.REFTYPE; 
							--Pranath UAT/640 RETRO WITH KERNEL  12-JUL-2019 ENDS								
                        END IF;--ipUseTable
                        --FCIS_12.1.0_ITR1_SFRNUM_21415366 starts
						l_fromentity :=''; 
						l_toentity   :='';
                        --FCIS_12.1.0_ITR1_SFRNUM_21415366 ends                          
                    End Loop;
					--Pranath UAT/640 16-JUL-2019 STARTS
					IF tSubFundID IS NOT NULL THEN
						IF NOT SFINSERTDERIVEDLOAD (tSubFundID,'02') THEN
							RAISE TLOADEXCEPTION;
						END IF;
					END IF;
					--Pranath UAT/640 16-JUL-2019 ENDS					
                End If;
            End If;
			--Ganesh Changes Ends
		END IF; --Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business

	ElsIf ipType = 'G' Then
		Dbg('Groupid is passed');
		For eachRecds in C_Load_Group Loop

			IF ipUseTable THEN
				Insert Into LoadOverrideInfoTempTbl
					(keystring
					,loadid
					,derivedloadid
					,fundid
					,loaddescription
					,amountorpercentage
					,groupid
					,groupdescription
					,applyretvalon
					,loadindicator
					,loadcalcmethod
					)
				Values  (
					ipKeyString
					,eachRecds.LoadID				--loadid
					,Null							--derivedloadid
					,Null							--fundid
					,eachRecds.LoadDescription		--loaddescription
					,eachRecds.amountorpercentage	--amountorpercentage
					,eachRecds.GroupID				--groupid
					,eachRecds.GroupDescription		--groupdescription
					,eachRecds.ApplyRetValOn		--applyretvalon
					,'F'
					,eachrecds.loadcalcmethod
					);
			ELSE
				tcount := pkgTransactionStructures.pkloadovdinfotemptbl.count+1;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).keystring := ipKeyString;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid := eachRecds.LoadID;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).derivedloadid := Null;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid := NULL;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loaddescription := eachRecds.LoadDescription;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).amountorpercentage := eachRecds.amountorpercentage;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid := eachRecds.GroupID;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupdescription := eachRecds.GroupDescription;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).applyretvalon := eachRecds.ApplyRetValOn;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadindicator := 'F';
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadcalcmethod := eachRecds.loadcalcmethod;
				--FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override starts
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fromentitytype :=NULL;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).toentitytype :=NULL;
				--FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override ends
				dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid);
				dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid);
				dbg('pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid '||pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid);
			END IF;--ipUseTable

		End Loop;

		if not sfinsertderivedload (ipFundOrGroupID) then
			RAISE tLoadException;
		end if;

	ElsIf ipType is null Then /* If ipType is blank, then just select all load from loadTbl. */

		IF C_Load%IsOpen then
			Close C_Load;
		End If;

		--Joseph for HSBC upgrade start
		--Vazeem@HSBC FCIS6.5 UAT/1927 Start Perf Tuning
		--For eachLoadTbl in C_Load Loop
		--Vazeem@HSBC FCIS6.5 UAT/1927 End
		--Joseph for HSBC upgrade end
		IF ipUseTable THEN
			Insert Into LoadOverrideInfoTempTbl
				(keystring
				,loadid
				,derivedloadid
				,fundid
				,loaddescription
				,amountorpercentage
				,groupid
				,groupdescription
				,applyretvalon
				,loadindicator)
			--Joseph for HSBC upgrade start
			/*Values  (
				ipKeyString
				,eachLoadTbl.LoadID		--loadid
				,Null					--derivedloadid
				,Null					--fundid
				,eachLoadTbl.LoadDescription	--loaddescription
				,eachLoadTbl.amountorpercentage	--amountorpercentage
				,Null					--groupid
				,Null					--groupdescription
				,Null					--applyretvalon
				,'F');  				--loadindicator
			*/
			SELECT ipKeyString
					,LoadId, Null, Null
					,LoadDescription, AmountOrPercentage
					,Null, Null, Null, 'F'
			FROM	LoadTbl  
			WHERE  	Auth_stat = 'A';
			Dbg('Number of Recs:'||SQL%ROWCOUNT);
			--Vazeem@HSBC FCIS6.5 UAT/1927 End Perf Tuning
			--Joseph for HSBC upgrade end
		
		ELSE
			--Joseph for HSBC upgrade start
			--Vazeem@HSBC FCIS6.5 UAT/1927 Start Perf Tuning
			For eachLoadTbl in C_Load Loop
			--Vazeem@HSBC FCIS6.5 UAT/1927 End Perf Tuning
			--Joseph for HSBC upgrade end
				tcount := pkgTransactionStructures.pkloadovdinfotemptbl.count+1;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).keystring := ipKeyString;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadid := eachLoadTbl.LoadID;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).derivedloadid := Null;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fundid := NULL;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loaddescription := eachLoadTbl.LoadDescription;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).amountorpercentage := eachLoadTbl.amountorpercentage;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupid := NULL;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).groupdescription := NULL;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).applyretvalon := NULL;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).loadindicator := 'F';
				--FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override starts
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).fromentitytype :=NULL;
				pkgTransactionStructures.pkloadovdinfotemptbl(tcount).toentitytype :=NULL;
				--FCIS 12.1.0.0.0_SWIFT_DEV_Commission_n_charge_override ends
			End Loop;	--Joseph for HSBC upgrade
		END IF;--ipUseTable

		--End Loop;		--Vazeem@HSBC FCIS6.5 UAT/1927

		if not sfinsertderivedload (null) then
			RAISE tLoadException;
		end if;


	End If;

	--9NT1440-FCIS 9.2-Kernel-SFR#11817832-GANESH.A -28-FEB-2011-STARTS--
	dbg('After succesful Operation Clear pkgCriteriaLoadEvaluation start');
	pkgCriteriaLoadEvaluation.spInitialize;
	dbg('After succesful Operation Clear pkgCriteriaLoadEvaluation End');
	--9NT1440-FCIS 9.2-Kernel-SFR#11817832-GANESH.A -28-FEB-2011-ENDS--

	opErrorCode	:= 'I-SUCCESS';
	opErrorNumber	:= 20056;
	opErrorDescription := 'Insertion Success';

	if nvl(ipCommitFlag,'~') = '~' then
		commit;
	end if;
	
	--Joseph for HSBC upgrade start
	pkgTxnBll_custom.ipUnitholderID := NULL;
	pkgTxnBll_custom.ipTxnIntermediary := NULL;
	pkgTxnBll_custom.ipAmountApplied := NULL;
	--Joseph for HSBC upgrade end

	Dbg('Exiting from spGetLoadOvrdTempInfo_h_custom successfully');

EXCEPTION
	WHEN tLoadException THEN
		if nvl(ipCommitFlag,'~') = '~' then
			rollback;
		end if;

		pkgTransactionStructures.pkloadovdinfotemptbl.delete;

		opErrorCode	:= 'I-FAIL';
		opErrorNumber	:= 20058;
		opErrorDescription := sqlerrm;
		Dbg('Error in spGetLoadOvrdTempInfo_h_custom tLoadException exception');
		Return;
		--Joseph for HSBC upgrade start
	--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business Start
	WHEN tTOBException THEN
			if nvl(ipCommitFlag,'~') = '~' then
				rollback;
			end if;
			
			pkgTransactionStructures.pkloadovdinfotemptbl.delete;			
			opErrorCode	:= 'E-TOBEXCEED';
			opErrorNumber	:= 20058;
			opErrorDescription := 'More then one TOB found';
			Dbg('Error in spGetLoadOvrdTempInfo_h_custom tTOBException exception');		
			Return;	
	--Harini::FCIS6.5::IFS-ORA365::FCIS 6.5.0.12.0HSBCHK::Lux Commission::Application of Terms of Business End
			--Joseph for HSBC upgrade end
	WHEN OTHERS THEN
		if nvl(ipCommitFlag,'~') = '~' then
			rollback;
		end if;

		pkgTransactionStructures.pkloadovdinfotemptbl.delete;

		opErrorCode	:= 'I-FAIL';
		opErrorNumber	:= 20058;
		opErrorDescription := sqlerrm;
		Dbg('Error in spGetLoadOvrdTempInfo_h_custom'||sqlerrm);
		Return;
END spGetLoadOvrdTempInfo_h_custom;
/
