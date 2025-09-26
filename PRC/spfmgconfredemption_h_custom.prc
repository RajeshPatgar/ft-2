CREATE OR REPLACE PROCEDURE spFmgConfRedemption_h_Custom
(
ipFundID           UnitHolderFundTbl.FundID%type,
ipUnitHolderID      UnitHolderFundTbl.UnitHolderID%type,
ipTxnDate           date ,
ipAppDate           date,
ipMakerID           RedemptionTbl.MAKER_ID%type,
ipConfirmAll        number,
ipKeyString         varchar2
--Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - Start
,ipModuleID         ConsolidatedTxnTbl.ModuleID%Type,
--Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - End
--Suman@FCIS5.10 - 9NT268 - UnSettled Trades - 21/12/2004 - Start
ipTransactionNumber consolidatedtxntbl.transactionnumber%type default NULL
--Suman@FCIS5.10 - 9NT268 - UnSettled Trades - 21/12/2004 - End
--Raja Start Retro For HSBC-SGP Migration on 26-aug-2008 >>
--Vasuki@AFS-LIVE5.10/257(CR76) On 04/Oct/2005 Start
,ipUpdHandOffStatus	Integer Default 0
--Vasuki@AFS-LIVE5.10/257(CR76) On 04/Oct/2005 End
--Raja End Retro For HSBC-SGP Migration on 26-aug-2008 <<
--FCIS 6.3 HSBC Development - KYC and AML Requirements - by Jai Mohan on 22-May-2006 - Start
,ipCommitFlag       VARCHAR2 DEFAULT NULL
--FCIS 6.3 HSBC Development - KYC and AML Requirements - by Jai Mohan on 22-May-2006 - End
)
AS
/*******************************************************************************

This source is part of the Oracle FLEXCUBE Investor Services Software System
and is copyrighted by Oracle Financial Services Software Limited.
All rights reserved.  No part of this work may be reproduced,
stored in a retrieval system, adopted or transmitted in any form or
by any means, electronic, mechanical, photographic, graphic,
optic recording or otherwise, translated in any language or
computer language, without the prior written permission of
Oracle Financial Services Software Limited.

Oracle Financial Services Software Limited.
10-11, SDF I, SEEPZ, Andheri (East),
MUMBAI - 400 096.
INDIA

Copyright © 2021 by
Oracle Financial Services Software Limited.

STORED PROCEDURE        : spFmgConfirmRedemption
PURPOSE                 : Confirms redemptions for those alloted transactions
                         which are more than t+(confirmationLag) days old.
                         Updates the confirmation date in allocation table to the
                         application date and inserts a record in ChequeTbl.
ARGUMENTS               : ipFundID ,ipUnitHolderID,ipConfirmationDate,
                        ipTransactionNumber,ipAMCID,ipRedemptionAmount,ipMakerID,ipMakerDate
AUTHOR                  : Dwaraknath A V
RETURN VALUE            : None
STORE PROCEDURES CALLED : None
TABLES ACCESSED         : None
OUTPUT PARAMETERS       : None
DATE CREATED            :
CHANGE LOG              :
CHANGED BY              : B.Satya narayana
CHANGE DATE             : 17/11/1997
PURPOSE                 : This Procedure acts as a Driver Procedure, because it is called
                        now from both front end as well as back end.
                        The code in this procedure is moved to the procedure spFmgConfRedemption.
CHANGED BY              : A.Prasanna Kumar
CHANGE DATE             : 28-Feb-2001
PURPOSE                 : Release 4.5 changes.SCF#203.STFR1
CHANGED BY              : Anirudh Ambekar
PURPOSE                 : Release 5.0 changes.SCF#155.STFR1
CHANGED BY              : Chitra R/ Ganapathy Subramanian S
CHANGE DATE             : 12 Aug 2002
PURPOSE                 : FundAMC Calendar Enhancements

**  Last Modified By        : T Prakash Kumar
**  Last Modified On        : 20/12/2004
**  Last Modified Reason    : FCIS5.10 - 9NT268 - UnSettled Trades

**  Last Modified By        : SUMAN KUMAR
**  Last Modified On        : 21/12/2004
**  Last Modified Reason    : FCIS5.10 - 9NT268 - UnSettled Trades
**  Last Modified By        : Jai Mohan V
**  Last Modified On        : 9th June 2006
**  Last Modified Reason    : FCIS6.3 ITR#1 SCF#373

**  Last Modified By        : Pushparaj
**  Last Modified On        : 17-Dec-2006
**  Last Modified Reason    : FCIS6.5, AFS-RETRO

**  Last Modified By        : Rakesh sampathraj
**  Last modified on        : 22/02/2008
**  Last modified reason    : HSBC CRF2211


**  Last Modified By         : Nagaraju B
** Last Modified on          : 29-June-2012
** Modified Reason           : IFS-ORA503::FCIS 6.5.0.19.0HSBCHK::CRNo-2599 -Stop Codes BRD

**  Last Modified By         : Ajay Varma R
** Last Modified on          : 04-FEB-2014
** Modified Reason           : CRF2820:: HSBC HONG KONG UPGRADE

**  Last Modified By        : Pradeep Saklani
**  Last modified on        : 19-02-2014
**  Last modified reason    : QC12757 Settlement Check Error Description

  **  Last Modified By        : Harish Thutupalli
  **  Last modified on        : 02-03-2015
  **  Last modified reason    : CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches
**********************************************************************************/

----FCIS_12.4.0.0.0$HSBCHK_R7 :: master account :: Manisha Jha :: 21-JUN-2018 :: STARTS-------------------------------------

TYPE ConfRedRec IS RECORD(
p_TRANSACTIONNUMBER ConfRedemptionProcessTbl.TRANSACTIONNUMBER%TYPE,
p_UNITHOLDERID      ConfRedemptionProcessTbl.UNITHOLDERID%TYPE,
p_FUNDID            ConfRedemptionProcessTbl.FUNDID%TYPE,
p_externalreferenceid unitholdertbl_custom.externalreferenceid%type
);
TYPE ty_ConfRedRec IS TABLE OF ConfRedRec INDEX BY BINARY_INTEGER;
p_ConfRedRec ty_ConfRedRec;
tSchemaName                Fcisschemalinktbl.SchemaName%Type;
T_COUNT                    NUMBER(5);
T_SchemaCOUNT              NUMBER(5);
TMaRecCount                NUMBER(5);

sql_stmt          varchar2(5000);

----FCIS_12.4.0.0.0$HSBCHK_R7 :: master account :: Manisha Jha :: 21-JUN-2018 :: ends-------------------------------------
opRetValue			    VARCHAR2(2);--manisha jha

--Harsh FMG Porting 16-Oct-2001 start
tFundID                 FundDemographicsTbl.FundID%Type;
tConfirmationLag        TxnProcessingRulesTbl.ConfirmationLag%Type;
tAMCID                  FundDemographicsTbl.AMCID%Type;
tFundBaseCurrency       FundDemographicsTbl.FundBaseCurrency%Type;
tRuleEffectiveDate      FundDemographicsTbl.RuleEffectiveDate%Type;
tErrorCtr               NUMBER := 0;
--Raman Starts Changes on 05-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
blnSettleTxn            Boolean := False;
tSpResultTblRec         SpResultTbl%RowType;
Type tConstblRec                is Table of ConsolidatedTxnTbl%RowType Index by Varchar2(16);
pkgConsTblRec           tConstblRec;
tCount                  Number(5) := 0;
--Raman Ends Changes on 05-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
--Vipul@HSBC FCIS 6.5 on 09-09-2009 PROD\2125 Start\
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
--tDefaultSettlmentDet			FundAddinfotbl.Otherinfo1%type;
tDefaultSettlmentDet			FundCustomInfoTbl_Custom.DefaultPaymentDetlSwitchOutFnd%TYPE;
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: End
tSubscriptionTransaction		ConsolidatedTxnTbl.TransactionNumber%Type;
tSubFundIDForSettlement			ConsolidatedTxnTbl.FundID%Type;
tSubscriptionTxnDate			ConsolidatedTxnTbl.TransactionDate%Type;
tPaidDate				TxnSettlementTbl.PaidDate%Type;
tSettlementDueDate			TxnSettlementTbl.SettlementDueDate%Type;
tPaymentDate				TxnSettlementTbl.PaymentDate%Type;
tAutoSettlement				TxnSettlementTbl.AutoSettlement%Type;
--Vipul@HSBC FCIS 6.5 on 09-09-2009 PROD\2125 End
--CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
tTempDate      TxnSettlementTbl.PaidDate%Type;
tREDCONFPAIDDT Clientctrytbl.Functionapplicable%TYPE;
--CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
--Kiran@HSBC FCIS6.5 On 24-MAR-2011 PROD/2977 start
tREDCONFCCYCHECK			Clientctrytbl.Functionapplicable%TYPE :=2;
tCCYCHECK					CHAR(1);
tEntityId					Varchar2(8);
--Kiran@HSBC FCIS6.5 On 24-MAR-2011 PROD/2977 End
--AnushaV-IFS-ORA138-FLEXCUBE V.IS 6.5.0.9.0HSBCHK Stop codes - 21st March 2011 - start
tRpoCode               Unitholderinfotbl.Rpocode%type;
--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade start on 25-Feb-2016
--tStopCode              paramallowedoperationstbl.stopsettlementcode%type;
tStopCode              PARAMALLOWOPERATIONSTBL_CUSTOM.stopsettlementcode%type;
--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
tStopCodeSpecific      clientctrytbl.functionapplicable%type;
--AnushaV-IFS-ORA138-FLEXCUBE V.IS 6.5.0.9.0HSBCHK Stop codes - 21st March 2011 - end

--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Auto settlement of the switch in leg  : sai kumar/Dinesh :: 23-Jun-2011 :: Start
tAutoSettleSwitch			Entitybasetbl.autosettleswitch%type;
PkgKeyString				Spresulttbl.KeyString%TYPE;
opSettled					Boolean := False;
tSubscriptionTxnNum			ConsolidatedTxntbl.TransactionNumber%type;
--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Auto settlement of the switch in leg  : sai kumar/Dinesh :: 23-Jun-2011 :: End

--Salonee @HSBC FCIS6.5 CRF2443 Transaction Activity Log Report 11-Oct-2011 Start
tCalledFromStatus		VARCHAR2(15):= 'ALLOCATION';
--Salonee @HSBC FCIS6.5 CRF2443 Transaction Activity Log Report 11-Oct-2011 End

-- Praveen UAT/4947 - Start
--FCIS_14.5.0.0.0$HSBCHK_Sprint5.5:: GLOBALTA-9418:: Mohan Sarma :: 22-Mar-2022 ::  STARTS
-- Commenting because to enable only CONFREDPRESDD
--tLuxSpecific      Clientctrytbl.Functionapplicable%TYPE :=2;
--FCIS_14.5.0.0.0$HSBCHK_Sprint5.5:: GLOBALTA-9418:: Mohan Sarma :: 22-Mar-2022 ::  ENDS
-- Praveen UAT/4947 - End
--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  STARTS
tConfRedPreSdd	  Clientctryamctbl_Custom.Functionapplicable%TYPE;
--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  ENDS
	-- Added By Tanmay R6#Issue no:-112
	tKycReceived 	CONSOLIDATEDTXNTBL.KYCRECEIVED%type;
------------MANISHA JHA------------

--Transaction shall move to Confirmed Allotted status if Confirm Redemption is run and FSD is not reached :: Jesmin :: Starts
--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint14:: UKTA-7110 - Internal Fix :: Jesmin :: 03-May-2019 :: Starts
--tUKTxnStatus  	Clientctrytbl.Functionapplicable%TYPE;	
--tUKTxnCount		PLS_INTEGER;
--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint14:: UKTA-7110 - Internal Fix :: Jesmin :: 03-May-2019 :: Ends
--Transaction shall move to Confirmed Allotted status if Confirm Redemption is run and FSD is not reached :: Jesmin :: Ends
/*CURSOR CUR_CONFIRMRED(p_TRANSACTIONNUMBER  CONSOLIDATEDTXNTBL.TRANSACTIONNUMBER%type) IS
SELECT  C.KYCRECEIVED,U.AMCID
FROM CONSOLIDATEDTXNTBL C, UNITHOLDERTBL U
WHERE C.UNITHOLDERID=U.UNITHOLDERID
AND   C.TRANSACTIONNUMBER=p_TRANSACTIONNUMBER
--AND   C.TRANSACTIONTYPE='03'
--AND   C.REFTYPE='03'
AND   C. RECORD_STAT='O'
AND   c.ONCE_AUTH='Y'
AND   C.OLDTRANSACTIONNUMBER IS  NULL;*/-- Extra cursor not required now.
-------------------------------------------
CURSOR c_ConfRed
IS
--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade start on 25-Feb-2016
--SELECT *
--FROM ConfRedemptionProcessTbl
SELECT c.*,d.PaidDate
FROM ConfRedemptionProcessTbl c,ConfRedProcessTbl_Custom d
--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade End on 25-Feb-2016
WHERE c.KeyString = ipKeyString
--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
AND c.TransactionNumber = d.transactionnumber
AND c.keystring = d.keystring
--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade End 25-Feb-2016
;

CURSOR c_FundDemographicsInfo
IS
SELECT AMCID, FundBaseCurrency, RuleEffectiveDate
FROM FundDemographicsTbl
WHERE FundID = tFundID
--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade start on 25-Feb-2016
--AND AuthType = 'A'
AND Auth_Stat = 'A'
--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade End on 25-Feb-2016
AND LatestRule <> 0;

CURSOR c_TPRInfo
IS
SELECT  ConfirmationLag
FROM    TxnProcessingRulesTbl
WHERE   FundID = tFundID
AND     RuleEffectiveDate = tRuleEffectiveDate
--AND     AuthType = 'A'  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade
AND     TransactionType = '03';


CURSOR c_FundInfo
IS
SELECT  Distinct FundID
FROM    ConsolidatedTxnTbl a
WHERE   FundID = NVL(ipFundID,FundID)
--Suman@FCIS5.10 - 9NT268 - UnSettled Trades - 21/12/2004>>
AND     TransactionNumber = NVL(ipTransactionNumber,TransactionNumber)
--Suman@FCIS5.10 - 9NT268 - UnSettled Trades - 21/12/2004<<
AND     UnitholderID = NVL(ipUnitholderID, UnitholderID)
AND     TransactionDate = NVL(ipTxnDate, TransactionDate)
AND     TransactionType = '03'
AND     AllotedFlag = 'Y'
AND     UnitsConfirmed > 0
-- AMBU FCIS 5.0 STR1 SCF#155
--Raman Starts Changes on 21-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
And     TxnModified = 0
--Raman Ends Changes on 21-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
AND CommunicationMode <> 'CW'
AND     TransactionNumber <> NVL(OldTransactionNumber,'~')
AND     Exists (SELECT 1
        FROM AllocationTbl b
        WHERE TransactionNumber = a.TransactionNumber
        AND ConfirmationDate IS Null)
--FundAMC Calendar Enhancements- start
--Raja Start Retro For HSBC-SGP Migration on 26-aug-2008 >>
--Anil@AFS-LIVE5.10/177 on 10-Sep-2005 Start >>
--Redemption confirmation should be allowed if fund declared as a holiday on system date....
AND     (Exists (SELECT 1
        FROM FundCalendarInfoTbl
        WHERE FundId=a.FundId And FundHoliday=0)
--Anil@AFS-LIVE5.10/177 on 10-Sep-2005 End   <<
		OR pkgclientctrystructures.pkafsspecific    != 0
--Raja End Retro For HSBC-SGP Migration on 26-aug-2008 <<
--FundAMC Calendar Enhancements- End
--Rakesh sampathraj starts on 22-jan-2008 for HSBC CRF2211
		OR pkgallocstructures_custom.pkHSBCSpecific    != 0);

--Rakesh sampathraj ends on 22-jan-2008 for HSBC CRF2211


--- Ambu added Communication mode in the cursor FCIS 5.0 STR1 SCF#155 24/Mar/2002
CURSOR c_TxnInfo
IS
SELECT  UnitholderID, TransactionNumber, PaymentMode, DateAlloted, TransactionCurrency,
    SettlementAmtInTxnCcy, NetAmtInFBCcy, SourceID
--fcis 5.5 afs/65 changes girish/harsh start 6/feb/2004
    ,PaymentStatus
--fcis 5.5 afs/65 changes girish/harsh end 6/feb/2004
--Raman Starts Changes on 21-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
    ,SubPaymentMode,GrossOrNet,SettlementAmtInFBCCy,TransactionDate,Fundid,TransactionCurrencyAmount,
    ExchangeRateApplied,AmountApplied,ProvisionalFlag,ClearingDate,PolicyNumber,TransactionMode,
    --Leela R / Vasuki A.N. on 23/Mar/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
    --ReferenceNumber,Ageingacrossdistributor,CommunicationMode,RefType
    ReferenceNumber,Ageingacrossdistributor,CommunicationMode,RefType,Percentapplied
    --Leela R / Vasuki A.N. on 23/Mar/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
--Raman Ends Changes on 21-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
FROM    ConsolidatedTxnTbl a
WHERE   FundID = tFundID
--Suman@FCIS5.10 - 9NT268 - UnSettled Trades - 21/12/2004>>
AND     TransactionNumber = NVL(ipTransactionNumber,TransactionNumber)
--Suman@FCIS5.10 - 9NT268 - UnSettled Trades - 21/12/2004<<
AND     UnitholderID = NVL(ipUnitholderID, UnitholderID)
AND     TransactionDate = NVL(ipTxnDate, TransactionDate)
AND     TransactionType = '03'
AND     AllotedFlag = 'Y'
AND     UnitsConfirmed > 0
--Raman Starts Changes on 21-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
And     TxnModified = 0
--Raman Ends Changes on 21-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
AND     TransactionNumber <> NVL(OldTransactionNumber,'~')
--Vazeem@HSBC FCIS6.1 UT#44 On 16-Feb-2006 Start
--To enable redemption confirmation before confirmation date
--AND     (DateAlloted + tConfirmationLag) <= ipAppDate
--Raja Start Retro For HSBC-SGP Migration on 26-aug-2008 >>
--Anil@AFS-LIVE5.10/226 on 06-Sep-2005 Start >>
AND 	((ipConfirmAll = -1 AND (DateAlloted + tConfirmationLag) <= ipAppDate) OR (ipConfirmAll = 1))
--Anil@AFS-LIVE5.10/226 on 06-Sep-2005 End   <<
--Raja End Retro For HSBC-SGP Migration on 26-aug-2008 <<

--Vazeem@HSBC FCIS6.1 UT#44 On 16-Feb-2006 End
AND     Exists (SELECT 1
        FROM AllocationTbl b
        WHERE TransactionNumber = a.TransactionNumber
        AND ConfirmationDate IS Null)
--Raja Start Retro For HSBC-SGP Migration on 26-aug-2008 >>
--Vasuki@AFS-LIVE5.10/257(CR76) On 04/Oct/2005 Start
--Distributor Handoff txns are confirmed from R environment as part of PaymentHandOff
And ((pkgAllocationStructures.pkgDistributorInstallation = 0) OR
	 (pkgAllocationStructures.pkgDistributorInstallation <> 0 And
	  Not Exists(Select 1 From Fcis_TransactionLinktbl
			    Where SourceTxnNumber = a.TransactionNumber)
	 )
	)
--Vasuki@AFS-LIVE5.10/257(CR76) On 04/Oct/2005 End
--Raja End Retro For HSBC-SGP Migration on 26-aug-2008 <<
AND CommunicationMode <> 'CW'   ;


--CRF2820-04/FEB/2014 Ajay Varma R-Start
CURSOR c_TxnInfoConfirmAll
IS
 SELECT DISTINCT a.UnitholderID,
       a.TransactionNumber,
       a.PaymentMode,
       a.DateAlloted,
       a.TransactionCurrency,
       a.SettlementAmtInTxnCcy,
       a.NetAmtInFBCcy,
       a.SourceID,
       a.PaymentStatus,
       a.SubPaymentMode,
       a.GrossOrNet,
       a.SettlementAmtInFBCCy,
       a.TransactionDate,
       a.Fundid,
       a.TransactionCurrencyAmount,
       a.ExchangeRateApplied,
       a.AmountApplied,
       a.ProvisionalFlag,
       a.ClearingDate,
       a.PolicyNumber,
       a.TransactionMode,
       a.ReferenceNumber,
       a.Ageingacrossdistributor,
       a.CommunicationMode,
       a.RefType,
       a.Percentapplied
  FROM ConsolidatedTxnTbl a,
       TxnProcessingRulesTbl    b,
       FundDemographicsTbl      c,
       ConfRedemptionProcessTbl d,
       txnsettlementtbl         e

 WHERE a.FundID = tFundID

   AND a.TransactionNumber = NVL(ipTransactionNumber, a.TransactionNumber)
   AND a.UnitholderID = NVL(ipUnitholderID, a.UnitholderID)
   AND a.TransactionDate = NVL(ipTxnDate, a.TransactionDate)
   AND b.TransactionType = a.TransactionType
   AND b.FundID = c.FundID
   AND b.FundID = a.FundID
   AND b.RuleEffectiveDate = c.RuleEffectiveDate
   AND c.LatestRule <> 0
   AND a.TransactionNumber = d.TransactionNumber(+)
   AND a.TransactionNumber = e.TransactionNumber
   --Debjyoti: HSBC PROD 14.4/UKTA-348 : 03-Nov-2022 :Starts
   --For uploaded txn the PaymentStatus flag in ConsolidatedTxnTbl is NULL so taking the PaymentStatus flag from Txnsettlementtbl
   --AND a.PaymentStatus = 'A'
   AND e.PaymentStatus = 'A'
   --Debjyoti: HSBC PROD 14.4/UKTA-348 : 03-Nov-2022 :Starts
   AND a.TransactionType = '03'
   AND a.AllotedFlag = 'Y'
   AND a.UnitsConfirmed > 0
      --Raman Starts Changes on 21-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
   AND a.TxnModified = 0
      --Raman Ends Changes on 21-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
   AND a.TransactionNumber <> NVL(OldTransactionNumber, '~')
   AND 	((ipConfirmAll = -1 AND (a.DateAlloted + tConfirmationLag) <= ipAppDate) OR (ipConfirmAll = 1 ))
   AND Exists
 (SELECT 1
          FROM AllocationTbl b
         WHERE TransactionNumber = a.TransactionNumber
           AND ConfirmationDate IS Null)
And ((pkgAllocationStructures.pkgDistributorInstallation = 0) OR
	 (pkgAllocationStructures.pkgDistributorInstallation <> 0 And
	  Not Exists(Select 1 From Fcis_TransactionLinktbl
			    Where SourceTxnNumber = a.TransactionNumber)
	 )
	)
   AND CommunicationMode <> 'CW';
--CRF2820-04/FEB/2014 Ajay Varma R-End

ContinueNext Exception;
--AFS Retro Hari@Blore 28/11/2005(Vasuki 5.4 UAT/251 Retro on 09/Apr/2004 Start)
--AFS Retro Hari@Blore 28/11/2005(Prathish/Girish@AFS 5.4 UAT/251 - 30-Dec-2003 - Start)
tConfLag Number;
tConfDate Date;
tTxnDate Date;
--AFS Retro Hari@Blore 28/11/2005(Prathish/Girish@AFS 5.4 UAT/251 - 30-Dec-2003 - End)
--Harsh FMG Porting 16-Oct-2001 end

--AFS Retro Hari@Blore 28/11/2005(Prathish/Girish@AFS 5.4 UAT/251 - 30-Dec-2003 - Start)
tErrorCode					ConfRedemptionProcessTbl.ErrorCode%TYPE;
tErrorDescription			ConfRedemptionProcessTbl.ErrorDescription%TYPE;
tErrorNumber				ConfRedemptionProcessTbl.ErrorNumber%TYPE;
--AFS Retro Hari@Blore 28/11/2005(Prathish/Girish@AFS 5.4 UAT/251 - 30-Dec-2003 - End)
--AFS Retro Hari@Blore 28/11/2005(Vasuki 5.4 UAT/251 Retro on 09/Apr/2004 End)


--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/296 - 28-Jul-2004 - Start)
tModuleID 					DefaultsTbl.FPKey%TYPE;
--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/296 - 28-Jul-2004 - End)
--Maruthi@HSBC FCIS6.5 UAT/1175 -Starts 02-07-07
tPaymentCurrency                Txnsettlementtbl.PaymentCurrency%Type;
--Maruthi@HSBC FCIS6.5 UAT/1175 -Ends 02-07-07
--Maruthi@HSBC FCIS6.5 UAT/1359 -Starts 02-07-07
tBulkUpdateREDS               clientctrytbl.FunctionApplicable%type;
--Maruthi@HSBC FCIS6.5 UAT/1359 -Starts 02-07-07
--Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - Start
--Raman Starts Changes on 20-06-2006-HSBC-ITR1-SCF#373-If Confirm All is not Selected then
--Transactions are not getting confirmed.
--Cursor c_GetConsTxnTbl(TxnNumber_In ConsolidatedTxnTbl.TransactionNumber%Type)
--Is
--Select TransactionDate, AgeingAcrossDistributor From ConsolidatedTxnTbl
--    Where TransactionNumber = TxnNumber_In;

Cursor c_GetConsTxnTbl(TxnNumber_In ConsolidatedTxnTbl.TransactionNumber%Type)
Is
Select  a.TransactionDate, a.AgeingAcrossDistributor,a.SettlementAmtInFBCcy,a.ReferenceNumber,
        a.TransactionMode, a.TransactionCurrencyAmount,a.ExchangeRateApplied,
        a.AmountApplied, a.TransactionType,a.AllotedFlag,a.GrossOrNet,a.PolicyNumber,
        --Leela R / Vasuki A.N. on 23/Mar/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
        --a.ProvisionalFlag,a.ClearingDate,a.CommunicationMode,a.RefType
        a.ProvisionalFlag,a.ClearingDate,a.CommunicationMode,a.RefType,Percentapplied,SettlementAmtInTxnCcy
	,a.unitholderid --AnushaV for HSBC:Luxembourg:IFSORA138:Stop Codes on 11th Jan 2011
	-- Nagaraju B IFS-ORA503::FCIS 6.5.0.19.0HSBCHK::CRNo-2599 :: Start on 29/06/2012
	,a.FundId
	-- Nagaraju B IFS-ORA503::FCIS 6.5.0.19.0HSBCHK::CRNo-2599 :: End on 29/06/2012
        --Leela R / Vasuki A.N. on 23/Mar/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
From    ConsolidatedTxnTbl a
Where   a.TransactionNumber = TxnNumber_In;
--Raman Ends Changes on 20-06-2006-HSBC-ITR1-SCF#373-If Confirm All is not Selected then

Cursor c_GetTPRInfo
    (FundId_In  TxnProcessingRulesTbl.FundID%Type,
    TxnDate_In  ConsolidatedTxnTbl.TransactionDate%Type)
Is
Select LinkToUnSettledInflows From TxnProcessingRulesTbl
    Where FundId = FundId_In And
    TransactionType = '03'
   --And  AuthType = 'A'  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade 
    And RuleEffectiveDate =
        (Select Max(RuleEffectiveDate) From Funddemographicstbl
                Where FundId = FundId_In And
                RuleEffectiveDate <= TxnDate_In And
				--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
               -- AuthType = 'A');
			    --Auth_Stat = 'A'
				--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
                ONCE_AUTH ='Y' AND RECORD_STAT ='O');
				--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
				--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
Cursor c_GetAgingDetails(TxnNumber_In   ConsolidatedTxnTbl.TransactionNumber%Type)
Is
Select 'N' as Settled From AgeingTbl a, UHBalLedgerTbl b
    Where a.TransactionNumber= TxnNumber_In And
    b.TransactionNumber = a.LinkTransactionNumber And
    --sushree AFS retro on 20/12/2006 start
	--Vasuki@AFS-LIVE5.10/245 On 21/Sep/2005 Start
	--In case of Overselling cases alloted with Zero units Linktxnnumber is same as Original Txnnumber
	a.TransactionNumber <> a.LinkTransactionNumber And
	--Vasuki@AFS-LIVE5.10/245 On 21/Sep/2005 End
    --sushree AFS retro on 20/12/2006 End
    b.Settled = 'N';

Cursor c_IsTxnPaymentConfirmedAtAMC
Is
Select b.ClearingHOffStatus From Moduleprofilesyn a, Fcis_TransactionLinkTbl b
    Where b.SourceTxnNumber = pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber And
    b.SourceInstallationType = a.Installtype And
    --b.SourceInstallationID = Decode(a.Installtype, 'M', a.AMCId, 'D', a.DistributorId) And
	b.SourceInstallationID = CASE a.Installtype WHEN 'M' THEN a.AMCId WHEN 'D' THEN a.DistributorId END AND
    a.ModuleId = ipModuleID;

blnFound    Boolean;
tSettled    UHBalLedgerTbl.Settled%Type;
--Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - End
-- Praveen HSBC UAT/3367 - Start
tOnline	NUMBER := 0;
-- Praveen HSBC UAT/3367 - End

--Vipul@HSBC FCIS6.5 On 28-Sep-2011 PROD/3389 start
tBERMUDASPECIFIC            Clientctrytbl.Functionapplicable%TYPE :=0;
--Vipul@HSBC FCIS6.5 On 28-Sep-2011 PROD/3389 End
--  Nagaraju B IFS-ORA503::FCIS 6.5.0.19.0HSBCHK::CRNo-2599 :: Start on 29/06/2012
tpkgError              SpResultTbl%ROWTYPE;
tRpoCount NUMBER;
tCodeCount NUMBER;
tRpoFundDemographics FundDemographicsTbl%ROWTYPE;
CURSOR c_Rpocodes(tUnitHolderId unitholdertbl.unitholderid%TYPE,tFundId ConsolidatedTxntbl.fundid%type)
IS
		--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  Start on 25-Feb-2016
		--SELECT a.rpocode
		SELECT a.StopCode rpocode
		--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
			  ,c.STOPSETTLEMENTCODE
		--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  Start on 25-Feb-2016
		   --FROM UHADDNRPOCODETBL         a
		     --,UHRPOENTITYMAPTBL         b
			 --,PARAMALLOWEDOPERATIONSTBL c
			 FROM UHSTOPCODERESTRICTIONTBL a
			   ,UHRPOENTITYMAPTBL_CUSTOM   b
			  ,PARAMALLOWOPERATIONSTBL_CUSTOM c
			  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
		 WHERE a.unitholderid = b.unitholderid
			 --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
			  -- AND a.rpocode = b.rpocode
			   AND a.StopCode = b.StopCode
			  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  end on 25-Feb-2016
			   AND a.unitholderid =tUnitHolderId
			   AND ((b.entityid in
					(tFundId
					 ,tRpoFundDemographics.FundFamily
					 ,tRpoFundDemographics.Legalentity
					)
					AND UPPER(EntityId) <> 'ALL') or (UPPER(EntityId) = 'ALL'))
					--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
				--AND c.paramvalue = b.rpocode
			    AND c.paramvalue = b.stopcode
			   --AND a.authrejectstatus = b.authrejectstatus
			   -- AND a.authrejectstatus = 'A'
			  -- AND c.authstatus = b.authrejectstatus
			 --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
			   AND b.entitytype  IN ('F','FF','G')
   UNION
			--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
			--SELECT d.rpocode
			SELECT d.StopCode rpocode
			--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
				,f.STOPSETTLEMENTCODE
			--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start	on 25-Feb-2016
			--FROM UHADDNRPOCODETBL      d
			--,PARAMALLOWEDOPERATIONSTBL f
			FROM UHSTOPCODERESTRICTIONTBL d
			,PARAMALLOWOPERATIONSTBL_CUSTOM f
			--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
			WHERE d.unitholderid = tUnitHolderId
			    --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start	 on 25-Feb-2016
				--and d.rpocode = f.paramvalue
				and d.StopCode = f.paramvalue
				--AND d.authrejectstatus = 'A'
				--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
				--AND f.authstatus = d.authrejectstatus --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade 
				and not exists
							--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
							/*(select 1 from uhrpoentitymaptbl g
							where 	d.unitholderid = g.unitholderid and d.rpocode=g.rpocode
									and d.authrejectstatus=g.authrejectstatus and g.unitholderid = tUnitHolderId)*/
							(select 1 from UHRPOENTITYMAPTBL_Custom g
							where 	d.unitholderid = g.unitholderid and d.StopCode=g.StopCode
							and g.unitholderid = tUnitHolderId)
							--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
	UNION
			--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
			--select h.rpocode
			select h.StopCode rpocode
			--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
				,i.STOPSETTLEMENTCODE
			--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start	 on 25-Feb-2016
			--from UHRPOENTITYMAPTBL    h
			--,PARAMALLOWEDOPERATIONSTBL i
			--where h.rpocode = i.paramvalue
			from UHRPOENTITYMAPTBL_CUSTOM  h
			,PARAMALLOWOPERATIONSTBL_CUSTOM i
			where h.stopcode = i.paramvalue
			--and h.authrejectstatus = i.authstatus
			--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
				and h.unitholderid = tUnitHolderId
				--and h.authrejectstatus = 'A'  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade 
				 AND ((h.entityid in
					(tFundId
					 ,tRpoFundDemographics.FundFamily
					 ,tRpoFundDemographics.Legalentity
					)
					AND UPPER(EntityId) <> 'ALL') or (UPPER(EntityId) = 'ALL'))
				AND entitytype in ('F','FF','G')
				-- Praveen UAT/4673 - Start
				/*
				and not exists
							(select 1 from UHADDNRPOCODETBL j
							where j.unitholderid = h.unitholderid and j.rpocode=h.rpocode
							and j.authrejectstatus=h.authrejectstatus and j.unitholderid = tUnitHolderId)
	;*/
	UNION
	SELECT e.rpocode, f.STOPSETTLEMENTCODE
	--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
	  --FROM UNITHOLDERINFOTBL e, PARAMALLOWEDOPERATIONSTBL f, UnitHolderTbl g
	  FROM UNITHOLDERINFOTBL e, PARAMALLOWOPERATIONSTBL_CUSTOM f, UnitHolderTbl g
	  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  end  on 25-Feb-2016
	 WHERE e.unitholderid = tUnitHolderId and e.unitholderid = g.unitholderid and
	 --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start  on 25-Feb-2016
	       --e.authrejectstatus = g.authrejectstatus and e.authrejectstatus = 'A' and
	  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  end on 25-Feb-2016
	       e.rpocode = f.paramvalue /*and e.authrejectstatus = f.authstatus nagaraju b hsbc upgrade*/ and
	       not exists
	 (select 1
			--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
	          --from uhrpoentitymaptbl h
			  from UHRPOENTITYMAPTBL_CUSTOM h
			  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  end  on 25-Feb-2016
	         where h.unitholderid = e.unitholderid and
			 --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start  on 25-Feb-2016
	              -- h.authrejectstatus = e.authrejectstatus and
	               --e.rpocode = h.rpocode and h.unitholderid = tUnitHolderId);
				   e.rpocode = h.stopcode and h.unitholderid = tUnitHolderId);
				 --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End  on 25-Feb-2016
	-- Praveen UAT/4673 End

tConfRedProcss Number;
 -- Nagaraju B IFS-ORA503::FCIS 6.5.0.19.0HSBCHK::CRNo-2599 :: End on 29/06/2012

 --FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #69 :: Joseph R K :: 17-Aug-16 :: Start
opRestriction NUMBER;
opErrorCode   spResultTbl.ErrorCode%TYPE;
opErrorDesc   spResultTbl.Description%TYPE;
--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #69 :: Joseph R K :: 17-Aug-16 :: End
tMod_No		ClearingTbl.Mod_No%TYPE; --FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016
-- Code merging of sprint 36-40  start
tUKTxnStatus  	Clientctrytbl.Functionapplicable%TYPE;	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint36 :: UKTA-15697  :: Sri Tatini :: 05-Mar-2020
-- Code merging of sprint 36-40  end
--FCIS_14.4.0.0.0$HSBCHK_Sprint_13 :: BSTA-7473 :: Bidisha :: 14-Dec-2020 :: Starts
tAUTOSETTSWOUT		ClientCtryAMCTbl_Custom.FunctionApplicable%TYPE;
--FCIS_14.4.0.0.0$HSBCHK_Sprint_13 :: BSTA-7473 :: Bidisha :: 14-Dec-2020 :: Ends

 --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
	PROCEDURE Dbg(p_msg VARCHAR2)  IS
		l_Msg     VARCHAR2(32767);
	BEGIN
		l_Msg := 'spFmgConfRedemption_h_Custom ==>'||p_Msg;
		Debug.Pr_Debug('UT' ,l_Msg);
	END Dbg;
--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016


BEGIN

	--Raja Start Retro For HSBC-SGP Migration on 01-Sep-2008 >>
	--If yes, then check for Linked Unsettled txns from ageing
	--Vasuki@AFS-LIVE5.10/257(CR76) On 04/Oct/2005 Start
	--Moved this portion from below
 --CRF2820-04/FEB/2014 Ajay Varma R-Start
  dbg('Inside  spFmgConfRedemption_h_Custom');
  dbg('ipFundID = '||ipFundID);
  dbg('ipUnitHolderID = '||ipUnitHolderID);
  dbg('ipTxnDate = '||ipTxnDate);
  dbg('ipAppDate = '||ipAppDate);
  dbg('ipConfirmAll = '||ipConfirmAll);
  dbg('ipMakerID = '||ipMakerID);
  dbg('ipKeyString = '||ipKeyString);
  dbg('ipModuleID = '||ipModuleID);
  dbg('ipTransactionNumber = '||ipTransactionNumber);
  dbg('ipUpdHandOffStatus = '||ipUpdHandOffStatus);
  dbg('ipCommitFlag = '||ipCommitFlag);
  dbg('pkgAllocationStructures.pkgDistributorInstallation = '||pkgAllocationStructures.pkgDistributorInstallation);
  dbg('pkgclientctrystructures.pkafsspecific = '||pkgclientctrystructures.pkafsspecific);
  dbg('pkgallocstructures.pkHSBCSpecific = '||pkgallocstructures_custom.pkHSBCSpecific);
  dbg('Pkgclientctrystructures_Custom.pkHSBCDefaultPymt = '||Pkgclientctrystructures_Custom.pkHSBCDefaultPymt);
   --CRF2820-04/FEB/2014 Ajay Varma R-End
        --Commented By Tanmay As HSBCHK_R6 Fix for Issue#No:112.
		/*
		----Manisha Jha FCIS_12.1.0.0.0$HSBCHK_R6 : HSBC Upgrade STARTS on 23_JAN_2018
        DBG('fetching records for new validation');
        OPEN CUR_CONFIRMRED(ipTransactionNumber);
        FETCH CUR_CONFIRMRED into c_kycReceived,lamcid;
        CLOSE CUR_CONFIRMRED;
        DBG('KYC RECEIVED'||c_kycReceived);
        DBG('AMCID RECEIVED'||lamcid);

		DBG('What is the Transaction Number coming ???'||ipTransactionNumber);

        PkgCustomUtils_Custom.spCmnCheckClientCtryAMC('WITHHELDPAYMENT',
                                                     lamcid,
                                                     opRetValue
                            );
        dbg('opretvalue'||opRetValue);
        IF opRetValue <> 0 AND c_kycReceived=0  THEN
          tErrorCode     := 'E-KYCNOTRECEIVED';
          tErrorDescription := 'Transaction KYC flag is No';
          Raise ContinueNext;
        END IF;
        ----Manisha Jha FCIS_12.1.0.0.0$HSBCHK_R6 : HSBC Upgrade ENDS on 23_JAN_2018
		*/
	--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  Start on 25-Feb-2016
	IF ipConfirmAll = 0 THEN
		UPDATE ConfRedProcessTbl_Custom
		SET KeyString = ipKeyString
		WHERE KeyString = '~'
		;
		dbg('No of Rows Updated '||sql%RowCount);
		SELECT COUNT(*) 
		INTO tConfRedProcss
		FROM ConfRedemptionProcessTbl
		WHERE KeyString = ipKeyString;
		dbg('tConfRedProcss '||tConfRedProcss);
	END IF;
	--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
	/*Start Sathiss On 23-Aug-2016 For HSBC FCIS_12.1.0.1 - IUT#236
	-- as per HSBC dot net version, confirmation date should always be appdate
	*/
	/*Thulasiram.s :: FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade :: ITR2 SFR#299 - 22-sep-2016 - Start
	Commented the below code as the confirmation date defaulting to appdate is based on the condition
	UPDATE	ConfRedemptionProcessTbl
	SET		ConfirmationDate 	= ipAppDate
	WHERE 	KeyString 			= ipKeyString;
	Thulasiram.s :: FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade :: ITR2 SFR#299 - 22-sep-2016 - End
	/*End Sathiss On 23-Aug-2016 For HSBC FCIS_12.1.0.1 - IUT#236*/
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 Start
	UPDATE 	ConfRedProcessTbl_Custom
	SET 	KeyString = ipKeyString
	WHERE 	KeyString = '~';
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 End
	If pkgclientctrystructures.pkafsspecific = 2 Then
		spcmncheckclientctry('AFSSPECIFIC',pkgclientctrystructures.pkafsspecific,ipmoduleid);
	End If;
	--Harini@HSBC FCIS6.5  CR-2407 Start

	IF Pkgclientctrystructures_Custom.pkHSBCDefaultPymt = 2 THEN
		dbg('Pkgclientctrystructures.pkHSBCDefaultPymt');
		Spcmncheckclientctry('HSBCDEFAULTPYMT',Pkgclientctrystructures_Custom.pkHSBCDefaultPymt,ipmoduleid);
	END IF;
	--Harini@HSBC FCIS6.5  CR-2407 End


	If pkgallocationstructures.pkgdistributorinstallation = 2 Then
		Select DistributorInstallation
		Into pkgAllocationStructures.pkgDistributorInstallation
		From DefaultsTbl
		Where FpKey = ipModuleID;
	End If;
	--Vasuki@AFS-LIVE5.10/257(CR76) On 04/Oct/2005 End
	--Raja End Retro For HSBC-SGP Migration on 01-Sep-2008 <<

    dbg('ipConfirmAll = '||ipConfirmAll);
	--Rakesh sampathraj starts on 22-jan-2008 for HSBC CRF2211
	IF Pkgallocstructures_custom.pkHSBCSpecific = 2 THEN
		Spcmncheckclientctry('HSBCSPECIFIC',pkgallocstructures_custom.pkHSBCSpecific,ipModuleID);
    	dbg('iNSIDE IF A'||pkgallocstructures_custom.pkHSBCSpecific);
	END IF;

	--Rakesh sampathraj ends on 22-jan-2008 for HSBC CRF2211
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 Start
	--Moved this count down, if confirmall is set as YES in frontend the count was happening before the insert.
	-- Praveen HSBC UAT/3367 - Start
	--dbg('check whether Process called from Online or Screen..');
	--BEGIN
	--	SELECT COUNT(1) INTO tOnline
	--	  FROM ConfRedemptionProcessTbl
	--	 WHERE KeyString = ipKeyString;
	--EXCEPTION
	--WHEN OTHERS THEN
	--	tOnline := 0;
	--END;
	-- Praveen HSBC UAT/3367 - End
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 Start
    IF  ipConfirmAll <> 0 THEN
	 --CRF2820-04/FEB/2014 Ajay Varma R-Start
        dbg('If confirmall is pressed '||ipConfirmAll);
	 --CRF2820-04/FEB/2014 Ajay Varma R-End
        IF  c_FundInfo%IsOpen THEN
            Close c_FundInfo;
        END IF;

        tFundID := null;

        --Raman Ends Changes on 25-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
        If pkgConsTblRec.Count > 0 Then
        dbg('pkgConsTblRec.Count = '||pkgConsTblRec.Count);
            pkgConsTblRec.Delete;
        End If;
        --Raman Ends Changes on 25-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9


        dbg('Before Looping the Cursor c_FundInfo');
        For EachFund In c_FundInfo Loop
            Begin
	     --CRF2820-04/FEB/2014 Ajay Varma R-Start
                dbg('Inside c_FundInfo cursor loop');
	      --CRF2820-04/FEB/2014 Ajay Varma R-End
                tFundID := EachFund.FundID;

                dbg('tFundID '||tFundID);
                IF c_FundDemographicsInfo%IsOpen THEN
                    Close c_FundDemographicsInfo;
                End IF;

                tRuleEffectiveDate := null;
                tAMCID := null;
                tFundBaseCurrency := null;
                tConfirmationLag := null;

                For EachFd In c_FundDemographicsInfo Loop
		 --CRF2820-04/FEB/2014 Ajay Varma R-Start
                    dbg('Inside c_FundDemographicsInfo cursor loop');
		     --CRF2820-04/FEB/2014 Ajay Varma R-End
                    tRuleEffectiveDate := EachFd.RuleEffectiveDate;
                    tAMCID := EachFd.AMCID;
                    tFundBaseCurrency := EachFd.FundBaseCurrency;
                End Loop;

                dbg('tRuleEffectiveDate '||tRuleEffectiveDate);
                dbg('tAMCID '||tAMCID);
                dbg('tFundBaseCurrency '||tFundBaseCurrency);
                IF tRuleEffectiveDate IS null or tAMCID IS null or tFundBaseCurrency IS null then
                    --Proceed with next fund
                    Raise ContinueNext;
                End IF;

                IF c_TPRInfo%IsOpen THEN
                    Close c_TPRInfo;
                End IF;

                For EachTPR In c_TPRInfo Loop
                    tConfirmationLag := EachTPR.ConfirmationLag;
                End Loop;

                dbg('tConfirmationLag '||tConfirmationLag);
                IF tConfirmationLag IS null THEN
                    --Proceed with next fund
                    Raise ContinueNext;
                End IF;

                IF c_TxnInfo%IsOpen THEN
                    Close c_TxnInfo;
                End IF;

                --CRF2820-04/FEB/2014 Ajay Varma R-Start
                IF c_TxnInfoConfirmAll%IsOpen THEN
                    Close c_TxnInfoConfirmAll;
                End IF;
                dbg('b4 loop');
                IF ipConfirmAll = 1 THEN
					For EachTxnConfm In c_TxnInfoConfirmAll Loop
					dbg('inside loop' ||EachTxnConfm.TransactionNumber);
						Insert Into ConfRedemptionProcessTbl (FundID,UnitholderID,TransactionNumber,AMCID,FundBaseCurrency,
							PaymentMode,DateAlloted,TransactionCurrency,SettlementAmtInTxnCcy,NetAmtInFBCcy,SourceID,KeyString,PaymentStatus,ConfirmationDate
						   --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
						   --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
						  --,
						  -- PaidDate)
						  )
						  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
							--CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
						Values (tFundID, EachTxnConfm.UnitholderID, EachTxnConfm.TransactionNumber,tAMCID,tFundBaseCurrency,
							EachTxnConfm.PaymentMode,EachTxnConfm.DateAlloted,EachTxnConfm.TransactionCurrency,
							EachTxnConfm.SettlementAmtInTxnCcy,EachTxnConfm.NetAmtInFBCcy,EachTxnConfm.SourceID,ipKeyString, EachTxnConfm.PaymentStatus,ipAppDate
						   --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
							--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
						 -- ,
						  -- tTempDate);
						  );

						--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 Start
						--Insert handled in custom layer as Paid date entered from screen is not getting updated
						--INSERT INTO ConfRedProcessTbl_Custom(TransactionNumber,KeyString,PaidDate)						  
						--VALUES(EachTxnConfm.TransactionNumber,ipKeyString,tTempDate);
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 End
						--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016

						--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
						--CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END

						pkgConsTblRec(EachTxnConfm.TransactionNumber).TransactionNumber          := EachTxnConfm.TransactionNumber;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).ReferenceNumber            := EachTxnConfm.ReferenceNumber;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).UnitholderID               := EachTxnConfm.UnitholderID;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).TransactionDate            := EachTxnConfm.TransactionDate;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).Fundid                     := tFundID;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).TransactionCurrency        := EachTxnConfm.TransactionCurrency;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).TransactionMode            := EachTxnConfm.TransactionMode;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).Sourceid                   := EachTxnConfm.Sourceid;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).TransactionCurrencyAmount  := EachTxnConfm.TransactionCurrencyAmount;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).ExchangeRateApplied        := EachTxnConfm.ExchangeRateApplied;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).AmountApplied              := EachTxnConfm.AmountApplied;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).TransactionType            := '03';
						pkgConsTblRec(EachTxnConfm.TransactionNumber).AllotedFlag                := 'Y';
						pkgConsTblRec(EachTxnConfm.TransactionNumber).GrossOrNet                 := EachTxnConfm.GrossOrNet;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).SettlementAmtinTxnCcy      := EachTxnConfm.SettlementAmtinTxnCcy;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).PolicyNumber               := EachTxnConfm.PolicyNumber;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).ProvisionalFlag            := EachTxnConfm.ProvisionalFlag;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).Settlementamtinfbccy       := EachTxnConfm.Settlementamtinfbccy;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).ClearingDate               := EachTxnConfm.ClearingDate;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).Ageingacrossdistributor    := EachTxnConfm.Ageingacrossdistributor;
						--CommunicationMode and RefType values are not populated which is Used in pkgAllocRedSwitchFns.sfFmgConfRedemption
						pkgConsTblRec(EachTxnConfm.TransactionNumber).CommunicationMode          := EachTxnConfm.CommunicationMode;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).RefType                    := EachTxnConfm.RefType;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).Percentapplied              := EachTxnConfm.Percentapplied;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).SettlementamtInFBCcy		 := EachTxnConfm.SettlementamtInFBCcy;
						pkgConsTblRec(EachTxnConfm.TransactionNumber).SettlementAmtInTxnCcy		 := EachTxnConfm.SettlementAmtInTxnCcy;

						dbg('Count of  pkgConsTblRec '||pkgConsTblRec.Count);
						dbg('p0'||sql%rowcount);
					End Loop;
                ELSE
					--CRF2820-04/FEB/2014 Ajay Varma R-End
					For EachTxn In c_TxnInfo Loop
						--fcis 5.5 afs/65 changes girish/harsh start 6/feb/2004
						dbg('inside loop' ||EachTxn.TransactionNumber);
						--Vazeem@HSBC FCIS6.2 UAT/139 On 16-Jun-2006 - Added ConfirmationDate at the end during Insert.
						Insert Into ConfRedemptionProcessTbl (FundID,UnitholderID,TransactionNumber,AMCID,FundBaseCurrency,
						PaymentMode,DateAlloted,TransactionCurrency,SettlementAmtInTxnCcy,NetAmtInFBCcy,SourceID,KeyString,PaymentStatus, ConfirmationDate               --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
						--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
						--,
						-- PaidDate)
						)
						--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  end on 25-Feb-2016
						--CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
						Values (tFundID, EachTxn.UnitholderID, EachTxn.TransactionNumber,tAMCID,tFundBaseCurrency,
						EachTxn.PaymentMode,EachTxn.DateAlloted,EachTxn.TransactionCurrency,
						EachTxn.SettlementAmtInTxnCcy,EachTxn.NetAmtInFBCcy,EachTxn.SourceID,ipKeyString, EachTxn.PaymentStatus, ipAppDate                --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
						--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  sta on 25-Feb-2016
						--  ,
						-- tTempDate);
						);

						--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 Start
						--Insert handled in custom layer as Paid date entered from screen is not getting updated
						--INSERT INTO ConfRedProcessTbl_Custom(TransactionNumber,KeyString,PaidDate)						  
						--VALUES(EachTxnConfm.TransactionNumber,ipKeyString,tTempDate);
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 End
						--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
						--CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
						--fcis 5.5 afs/65 changes girish/harsh end 6/feb/2004
						--Raman Ends Changes on 25-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9

						pkgConsTblRec(EachTxn.TransactionNumber).TransactionNumber          := EachTxn.TransactionNumber;
						pkgConsTblRec(EachTxn.TransactionNumber).ReferenceNumber            := EachTxn.ReferenceNumber;
						pkgConsTblRec(EachTxn.TransactionNumber).UnitholderID               := EachTxn.UnitholderID;
						pkgConsTblRec(EachTxn.TransactionNumber).TransactionDate            := EachTxn.TransactionDate;
						pkgConsTblRec(EachTxn.TransactionNumber).Fundid                     := tFundID;
						pkgConsTblRec(EachTxn.TransactionNumber).TransactionCurrency        := EachTxn.TransactionCurrency;
						pkgConsTblRec(EachTxn.TransactionNumber).TransactionMode            := EachTxn.TransactionMode;
						pkgConsTblRec(EachTxn.TransactionNumber).Sourceid                   := EachTxn.Sourceid;
						pkgConsTblRec(EachTxn.TransactionNumber).TransactionCurrencyAmount  := EachTxn.TransactionCurrencyAmount;
						pkgConsTblRec(EachTxn.TransactionNumber).ExchangeRateApplied        := EachTxn.ExchangeRateApplied;
						pkgConsTblRec(EachTxn.TransactionNumber).AmountApplied              := EachTxn.AmountApplied;
						pkgConsTblRec(EachTxn.TransactionNumber).TransactionType            := '03';
						pkgConsTblRec(EachTxn.TransactionNumber).AllotedFlag                := 'Y';
						pkgConsTblRec(EachTxn.TransactionNumber).GrossOrNet                 := EachTxn.GrossOrNet;
						pkgConsTblRec(EachTxn.TransactionNumber).SettlementAmtinTxnCcy      := EachTxn.SettlementAmtinTxnCcy;
						pkgConsTblRec(EachTxn.TransactionNumber).PolicyNumber               := EachTxn.PolicyNumber;
						pkgConsTblRec(EachTxn.TransactionNumber).ProvisionalFlag            := EachTxn.ProvisionalFlag;
						pkgConsTblRec(EachTxn.TransactionNumber).Settlementamtinfbccy       := EachTxn.Settlementamtinfbccy;
						pkgConsTblRec(EachTxn.TransactionNumber).ClearingDate               := EachTxn.ClearingDate;
						pkgConsTblRec(EachTxn.TransactionNumber).Ageingacrossdistributor    := EachTxn.Ageingacrossdistributor;
						--Raman Starts Changes on 27-06-2006 For FCIS6.3-ITR2-SCF#58
						--CommunicationMode and RefType values are not populated which is Used in pkgAllocRedSwitchFns.sfFmgConfRedemption
						pkgConsTblRec(EachTxn.TransactionNumber).CommunicationMode          := EachTxn.CommunicationMode;
						pkgConsTblRec(EachTxn.TransactionNumber).RefType                    := EachTxn.RefType;
						--Raman Ends Changes on 27-06-2006 For FCIS6.3-ITR2-SCF#58

						--Leela R / Vasuki A.N. on 23/Mar/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
						pkgConsTblRec(EachTxn.TransactionNumber).Percentapplied              := EachTxn.Percentapplied;
						pkgConsTblRec(EachTxn.TransactionNumber).SettlementamtInFBCcy		 := EachTxn.SettlementamtInFBCcy;
						pkgConsTblRec(EachTxn.TransactionNumber).SettlementAmtInTxnCcy		 := EachTxn.SettlementAmtInTxnCcy;
						--Leela R / Vasuki A.N. on 23/Mar/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end

						dbg('Count of  pkgConsTblRec '||pkgConsTblRec.Count);
						--Raman Ends Changes on 25-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9

						dbg('p0'||sql%rowcount);
					End Loop;
				--CRF2820-04/FEB/2014 Ajay Varma R-Start
                END IF;
                --CRF2820-04/FEB/2014 Ajay Varma R-End

                --FCIS 6.3 HSBC Development - COMMIT/ROLLBACK operation based on commitflag- by Jai Mohan on 22-May-2006
                IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
                    COMMIT; --Commiting the insert into temp table
                END IF;

            Exception
                When ContinueNext THEN
                    --FCIS_12.4.0.0.0$HSBCHK_R16 - Praveena :: Sonar Changes STARTS
					--Null;
					   Dbg('Line @  	' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
					--FCIS_12.4.0.0.0$HSBCHK_R16 - Praveena :: Sonar Changes end
                When Others THEN
				   --Ashok-Production QC-878-HSBC - FCIS6.5 - 03-Mar-08 - Start
				   dbg('Inside Others');
				   Delete FROM ConfRedemptionProcessTbl where KeyString = ipKeyString;
				   Delete FROM ConfRedProcessTbl_Custom where KeyString = ipKeyString;--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade 
				   Delete FROM AsyncProcessTbl WHERE Activity = 'CONFREDEMPTION';
				   spInsertResultTbl('I-FAIL', '',SUBSTR(SQLERRM,1,150),'spFmgConfRedemption_h_Custom',ipKeystring,20043);
				   --Ashok-Production QC-878-HSBC - FCIS6.5 - 03-Mar-08 - End

                    --FCIS 6.3 HSBC Development - COMMIT/ROLLBACK operation based on commitflag- by Jai Mohan on 22-May-2006
                    IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
                        COMMIT;
                    END IF;

                    Return;
            End;
        End Loop;

    End IF;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 Start
	--Moved this count here, if confirmall is set as YES in frontend the count was happening before the insert.
	-- Praveen HSBC UAT/3367 - Start
	dbg('check whether Process called from Online or Screen..');
	BEGIN
		SELECT COUNT(1) INTO tOnline
		  FROM ConfRedemptionProcessTbl
		 WHERE KeyString = ipKeyString;
	EXCEPTION
	WHEN OTHERS THEN
		tOnline := 0;
	END;
	dbg('check whether Process called from Online or Screen..');
	-- Praveen HSBC UAT/3367 - End
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 End

	--AFS Retro Hari@Blore 28/11/2005(Prathish/Girish@AFS 5.4 UAT/251 - 30-Dec-2003 - Start)
		--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
		DELETE FROM ConfRedProcessTbl_Custom
		WHERE (TRANSACTIONNUMBER,keystring) IN (SELECT TRANSACTIONNUMBER,keystring FROM ConfRedemptionProcessTbl WHERE ErrorCode IS NOT NULL);
		--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
		DELETE FROM ConfRedemptionProcessTbl where ErrorCode IS NOT NULL; --Delete statement missing for _custom
	--AFS Retro Hari@Blore 28/11/2005(Prathish/Girish@AFS 5.4 UAT/251 - 30-Dec-2003 - End)

    dbg('p1');
    pkgAllocationStructures.pkgUHTxnRecord.PaymentMode := null;
    pkgAllocationStructures.pkgUHTxnRecord.DateAlloted  := null;
    pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency := null;
    pkgAllocationStructures.pkgUHTxnRecord.SettlementAmtInTxnCcy := null;
    pkgAllocationStructures.pkgUHTxnRecord.NetAmtInFBCcy := null;
    pkgAllocationStructures.pkgUHTxnRecord.SourceID := null;
    pkgAllocationStructures.pkgAppDate := null;
    pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber := null;
    pkgAllocationStructures.pkgAllocFndRulesRecord.AMCID := null;
    pkgAllocationStructures.pkgUHTxnRecord.UnitHolderID := null;
    pkgAllocationStructures.pkgUHTxnRecord.FundID := null;
    pkgAllocationStructures.pkgAllocFndRulesRecord.FundBaseCurrency := null;
    --fcis 5.5 afs/65 changes girish/harsh start 6/feb/2004
    pkgAllocationStructures.pkgUHTxnRecord.PaymentStatus := Null;
    --fcis 5.5 afs/65 changes girish/harsh end 6/feb/2004
    IF c_ConfRed%IsOpen THEN
        Close c_ConfRed;
    End IF;

    dbg('Before c_ConfRed Cursor');
    For EachRec In c_ConfRed Loop
        --Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - Start
        Begin
	--CRF2820-04/FEB/2014 Ajay Varma R-Start
            dbg('Inside c_ConfRed loop');
	--CRF2820-04/FEB/2014 Ajay Varma R-End
            --Vazeem@HSBC FCIS6.1 UT#44 On 16-Feb-2006 --Added SavePoint Below
            SAVEPOINT SPCONFRED;
        --Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - End
            --Initialize /assign variables
            pkgAllocationStructures.pkgUHTxnRecord.PaymentMode      := EachRec.PaymentMode;
            pkgAllocationStructures.pkgUHTxnRecord.DateAlloted      := EachRec.DateAlloted;
            pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency  := EachRec.TransactionCurrency;
            pkgAllocationStructures.pkgUHTxnRecord.SettlementAmtInTxnCcy    := EachRec.SettlementAmtInTxnCcy;
            pkgAllocationStructures.pkgUHTxnRecord.NetAmtInFBCcy        := EachRec.NetAmtInFBCcy;
            pkgAllocationStructures.pkgUHTxnRecord.SourceID         := EachRec.SourceID;
            pkgAllocationStructures.pkgAppDate              := ipAppDate;
            pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber    :=  EachRec.TransactionNumber;
            pkgAllocationStructures.pkgAllocFndRulesRecord.AMCID        :=  EachRec.AMCID;
            pkgAllocationStructures.pkgUHTxnRecord.UnitHolderID         :=  EachRec.UnitHolderID;
            pkgAllocationStructures.pkgUHTxnRecord.FundID           :=  EachRec.FundID;
            pkgAllocationStructures.pkgAllocFndRulesRecord.FundBaseCurrency := EachRec.FundBaseCurrency;
            --fcis 5.5 afs/65 changes girish/harsh start 6/feb/2004
            pkgAllocationStructures.pkgUHTxnRecord.PaymentStatus := EachRec.PaymentStatus;
            --fcis 5.5 afs/65 changes girish/harsh end 6/feb/2004

            dbg('p2' || pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber);
			/*Start Sathiss On 23-Aug-2016 For HSBC FCIS_12.1.0.1 - IUT#251*/
			-- AMC ID should be fetched from fund rules as multiple funds can be settled at a time
			-- AMC ID is fetching properly when ipConfirmAll is 1
			IF  ipConfirmAll = 0 THEN
				SELECT	AMCID
				INTO	pkgAllocationStructures.pkgAllocFndRulesRecord.AMCID
				FROM	FundDemographicsTbl
				WHERE	FundID		= EachRec.FundID
				AND		LatestRule	<> 0;
				Dbg ('EachRec.FundID : ' || EachRec.FundID);
				Dbg ('pkgAllocationStructures.pkgAllocFndRulesRecord.AMCID : ' || pkgAllocationStructures.pkgAllocFndRulesRecord.AMCID);
			END IF;
			/*End Sathiss On 23-Aug-2016 For HSBC FCIS_12.1.0.1 - IUT#251*/
            --Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - Start
            blnFound := False;

            If Not pkgConsTblRec.Exists(pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber) Then
                dbg('Before Looping the Cursor c_GetConsTxnTbl');
                For EachTxn In c_GetConsTxnTbl
                    (pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber)
                Loop
                    dbg('Inside the Cursor c_GetConsTxnTbl');
                    blnFound := True;
                    pkgAllocationStructures.pkgUHTxnRecord.TransactionDate          := EachTxn.TransactionDate;
                    pkgAllocationStructures.pkgUHTxnRecord.Ageingacrossdistributor  := EachTxn.AgeingAcrossDistributor;
                    --Raman Starts Changes on 20-06-2006-HSBC-ITR1-SCF#373-If Confirm All is not Selected then
                    --Transactions are not getting confirmed.
                    pkgAllocationStructures.pkgUHTxnRecord.ReferenceNumber          := EachTxn.ReferenceNumber;
                    pkgAllocationStructures.pkgUHTxnRecord.TransactionMode          := EachTxn.TransactionMode;
                    pkgAllocationStructures.pkgUHTxnRecord.TransactionAmount        := EachTxn.TransactionCurrencyAmount;
                    pkgAllocationStructures.pkgUHTxnRecord.ExchangeRateApplied      := EachTxn.ExchangeRateApplied;
                    pkgAllocationStructures.pkgUHTxnRecord.AmountApplied            := EachTxn.AmountApplied;
                    pkgAllocationStructures.pkgUHTxnRecord.TransactionType          := EachTxn.TransactionType;
                    pkgAllocationStructures.pkgUHTxnRecord.AllotedFlag              := EachTxn.AllotedFlag;
                    pkgAllocationStructures.pkgUHTxnRecord.GrossOrNet               := EachTxn.GrossOrNet;
                    pkgAllocationStructures.pkgUHTxnRecord.PolicyNumber             := EachTxn.PolicyNumber;
                    pkgAllocationStructures.pkgUHTxnRecord.ProvisionalFlag          := EachTxn.ProvisionalFlag;
                    pkgAllocationStructures.pkgUHTxnRecord.settlementamtinfbccy     := EachTxn.settlementamtinfbccy;
                    pkgAllocationStructures.pkgUHTxnRecord.ClearingDate             := EachTxn.ClearingDate;
                    --Raman Starts Changes on 27-06-2006 For FCIS6.3-ITR2-SCF#58
                    --CommunicationMode and RefType values are not populated which is Used in pkgAllocRedSwitchFns.sfFmgConfRedemption
                    pkgAllocationStructures.pkgUHTxnRecord.RefType                  := EachTxn.RefType;
                    pkgAllocationStructures.pkgUHTxnRecord.Communicationmode        := EachTxn.Communicationmode;
                    --Raman Ends Changes on 27-06-2006 For FCIS6.3-ITR2-SCF#58
                    --Raman Ends Changes on 20-06-2006-HSBC-ITR1-SCF#373-If Confirm All is not Selected then
                    --Leela R / Vasuki A.N. on 23/Mar/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
                    pkgAllocationStructures.pkgUHTxnRecord.PercentApplied         	:= EachTxn.Percentapplied;
                    pkgAllocationStructures.pkgUHTxnRecord.SettlementamtInFBCcy		:= EachTxn.SettlementamtInFBCcy;
                    pkgAllocationStructures.pkgUHTxnRecord.SettlementAmtInTxnCcy	:= EachTxn.SettlementAmtInTxnCcy;
                    --Leela R / Vasuki A.N. on 23/Mar/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
                    --AnushaV-IFS-ORA138-FLEXCUBE V.IS 6.5.0.9.0HSBCHK Stop codes - 21st March 2011 - start
                    spCmnCheckClientCtry('CHECKSTOPCODES',tStopCodeSpecific,ipModuleID);
                    dbg('tStopCodeSpecific' || tStopCodeSpecific);
        			If tStopCodeSpecific <> 0 then
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #69 :: Joseph R K :: 17-Aug-16 :: Start						
					/*
						-- Nagaraju B IFS-ORA503::FCIS 6.5.0.19.0HSBCHK::CRNo-2599 :: Start on 29/06/2012
						pkgStandingInstructionDal.spGetFundDemographicsInfo(EachTxn.FundId,EachTxn.TransactionDate,tRpoFundDemographics,tpkgError);
						select sum(totcount) INTO tRpoCount from
						(
								SELECT COUNT(*) totcount
								--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade start on 25-Feb-2016
								-- FROM UHRPOENTITYMAPTBL
								FROM UHRPOENTITYMAPTBL_CUSTOM
								--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade End on 25-Feb-2016
								  WHERE unitholderid  = EachTxn.Unitholderid
								 -- AND AUTHREJECTSTATUS = 'A'  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade
							UNION
								select count(*) totcount
								--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade start on 25-Feb-2016
								--from UHADDNRPOCODETBL d
								from UHSTOPCODERESTRICTIONTBL d
								--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade End on 25-Feb-2016
								where d.unitholderid =EachTxn.Unitholderid
								--AND AUTHREJECTSTATUS = 'A'  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade
						);
						dbg('tRpoCount is  :: ' || tRpoCount);
						SELECT COUNT(*) INTO tCodeCount
						--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade start on 25-Feb-2016
						-- FROM UHRPOENTITYMAPTBL k
						FROM UHRPOENTITYMAPTBL_CUSTOM k
						--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade End on 25-Feb-2016
						  WHERE k.unitholderid  = EachTxn.Unitholderid
						 -- AND k.AUTHREJECTSTATUS = 'A'  Nagaraju b hsbc upgarade
						  and exists (select 1 from unitholderinfotbl j
							where j.unitholderid = k.unitholderid
							--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade start  on 25-Feb-2016
							--and j.authrejectstatus = k.authrejectstatus
							--and j.rpocode = k.rpocode and j.unitholderid =EachTxn.Unitholderid)
							and j.rpocode = k.stopcode and j.unitholderid =EachTxn.Unitholderid)
							--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade End on 25-Feb-2016
						  ;
						IF tCodeCount = 0 THEN
							-- Nagaraju B IFS-ORA503::FCIS 6.5.0.19.0HSBCHK::CRNo-2599 :: End on 29/06/2012
							--Rakesh@ IFS-ORA138 : FCIS6.5.0.9.0HSBCHK : ITR1 : SFR#30 Start
							BEGIN
								--Rakesh@ IFS-ORA138 : FCIS6.5.0.9.0HSBCHK : ITR1 : SFR#30 End
								 SELECT A.RPOCODE,
											B.STOPSETTLEMENTCODE
									 INTO tRpoCode,
										  tStopCode
									 FROM UNITHOLDERINFOTBL A,
									 --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade start on 25-Feb-2016
										  --PARAMALLOWEDOPERATIONSTBL B
										  PARAMALLOWOPERATIONSTBL_CUSTOM B
									 --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  end on 25-Feb-2016
									 WHERE UNITHOLDERID = EachTxn.Unitholderid
									 --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade start on 25-Feb-2016
									  --AND a.authrejectstatus = 'A'
									  --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Stop Codes Handling: sai kumar :: 26-JUN-2011 :: Start
									  --And B.AuthStatus = 'A'
									  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade End on 25-Feb-2016
									  --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Stop Codes Handling: sai kumar :: 26-JUN-2011 :: End
								  AND a.rpocode = b.paramvalue;
								--Rakesh@ IFS-ORA138 : FCIS6.5.0.9.0HSBCHK : ITR1 : SFR#30 Start
							EXCEPTION
								WHEN NO_DATA_FOUND THEN
								tStopCode := '0';
							END;
							--Rakesh@ IFS-ORA138 : FCIS6.5.0.9.0HSBCHK : ITR1 : SFR#30 End
							--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Stop Codes: Sai Kumar :: 29-Jun-2011 :: Start
							If EachTxn.TransactionType = '03'  and EachTxn.TransactionType <> 'PS' Then
								--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Stop Codes: Sai Kumar :: 29-Jun-2011 :: End
								IF SubStr(tStopCode, 3,1) = '1' THEN
								  dbg('STOPACCOUNT is issued for REDEMPTION-SETTLEMENT to this Unitholder' || tRpoCode);
										tErrorCode := 'E-STOPCODE';
											  tErrorDescription := 'STOPACCOUNT is issued for REDEMPTION-SETTLEMENT to this Unitholder' || tRpoCode;
											  tErrorNumber := 20044;
												Raise ContinueNext;
								END IF;
								--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Stop Codes: Sai Kumar :: 29-Jun-2011 :: Start
							End If;

							If EachTxn.TransactionType = '03'  and EachTxn.TransactionType = 'PS' Then
								IF SubStr(tStopCode, 4,1) = '1' THEN
										dbg('STOPACCOUNT is issued for PSEUDO SWITCH OUT-SETTLEMENT to this Unitholder' || tRpoCode);
										tErrorCode := 'E-STOPCODE';
										tErrorDescription := 'STOPACCOUNT is issued for PSEUDO SWITCH OUT-SETTLEMENT to this Unitholder' || tRpoCode;
										tErrorNumber := 20044;
										Raise ContinueNext;
								END IF;
							End If;
							--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Stop Codes: Sai Kumar :: 29-Jun-2011 :: End
							 -- Nagaraju B IFS-ORA503::FCIS 6.5.0.19.0HSBCHK::CRNo-2599 :: Start on 29/06/2012
						END IF;
						IF tRpoCount > 0 THEN
							FOR EachRpo IN c_Rpocodes(EachTxn.UnitHolderId,EachTxn.FundId)
							LOOP
								If EachTxn.TransactionType = '03'  and EachTxn.TransactionType <> 'PS' Then
									IF SubStr(EachRpo.STOPSETTLEMENTCODE, 3,1) = '1' THEN
									  dbg('STOPACCOUNT is issued for REDEMPTION-SETTLEMENT to this Unitholder' || EachRpo.RpoCode);
											tErrorCode := 'E-STOPCODE';
												  tErrorDescription := 'STOPACCOUNT is issued for REDEMPTION-SETTLEMENT to this Unitholder' || EachRpo.RpoCode;
												  tErrorNumber := 20044;
													Raise ContinueNext;
									END IF;
								End If;

								If EachTxn.TransactionType = '03'  and EachTxn.TransactionType = 'PS' Then
									IF SubStr(EachRpo.STOPSETTLEMENTCODE, 4,1) = '1' THEN
											dbg('STOPACCOUNT is issued for PSEUDO SWITCH OUT-SETTLEMENT to this Unitholder' || EachRpo.RpoCode);
											tErrorCode := 'E-STOPCODE';
											tErrorDescription := 'STOPACCOUNT is issued for PSEUDO SWITCH OUT-SETTLEMENT to this Unitholder' || EachRpo.RpoCode;
											tErrorNumber := 20044;
											Raise ContinueNext;
									END IF;
								End If;
							END LOOP;
						END IF;
						-- Nagaraju B IFS-ORA503::FCIS 6.5.0.19.0HSBCHK::CRNo-2599 :: End on 29/06/2012
						*/						
					
						--FDD_FCIS_12.4.0.0.0$HSBCHK_R9_Status Codes_V1 :: SAGAR :: 10-JAN-2019
						-- Added pkgValidateUHStopAcc_Custom pkg as moving standalone sfValidateUHStopAccount_Custom to pkg :: SAGAR :: 10-JAN-2019
						--IF NOT sfValidateUHStopAccount_Custom(ipUnitholderID    => EachTxn.UnitholderID,
						IF NOT pkgValidateUHStopAcc_Custom.sfValidateUHStopAccount_Custom(ipUnitholderID    => EachTxn.UnitholderID,
															  ipFundId          => EachTxn.FundID,
															  ipTxnDate         => EachTxn.TransactionDate,
															  ipCalledFrom      => 'REDCONF',
															  opErrorCode       => opErrorCode,
															  opErrorDesc       => opErrorDesc,
															  opRestriction     => opRestriction,
															  ipTransactionType => EachTxn.TransactionType,
															  ipRefType         => EachTxn.RefType,
															  ipComMode         => EachTxn.Communicationmode,
															  referenceNumber	=> EachTxn.ReferenceNumber) THEN  --FCIS_12.1.0.0.0$0$HSBCHK_R9 :: IUT :: #109 :: Chandra :: 12-Feb-19 :: changes
																				  
							Dbg('Failed in pkgValidateUHStopAcc_Custom.sfValidateUHStopAccount_Custom when called from spFmgConfRedemption_h_Custom for transactionnumber= ' ||
								pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber);
						ELSE
							Dbg('opRestriction--->'||opRestriction);
							Dbg('opErrorCode--->'||opErrorCode);
							Dbg('opErrorDesc--->'||opErrorDesc);

							IF opRestriction = '0' THEN
								tErrorCode     := 'I-SUCCESS';
								tErrorDescription   := 'Stop account validations need not be done.';
								tErrorNumber   := 20056;


							ELSIF opRestriction = '1' THEN
								-- Error...
								tErrorCode     := opErrorCode;
								tErrorDescription   := opErrorDesc;
								tErrorNumber   := 20348;								
								Raise ContinueNext;
								
							END IF;
						END IF;
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #69 :: Joseph R K :: 17-Aug-16 :: End					
						
					End If;
				--AnushaV-IFS-ORA138-FLEXCUBE V.IS 6.5.0.9.0HSBCHK Stop codes - 21st March 2011 - end
				End Loop;
				dbg('Outside the Cursor c_GetConsTxnTbl Loop');
				If Not blnFound Then
					--Vazeem@HSBC Retro From AFS On 15-Feb-2006 Start
					--Start Anil@AFS FCIS 5.10 Retro Setup on 28-02-2005 >>
					--Added For FCIS 5.10 Retro Setup@AFS
					tErrorCode := 'E-SELECT';
					tErrorDescription := 'Transaction details not found';
					tErrorNumber := 20043;
					--Added For FCIS 5.10 Retro Setup@AFS
					--End   Anil@AFS FCIS 5.10 Retro Setup on 28-02-2005 <<
					--Vazeem@HSBC Retro From AFS On 15-Feb-2006 End
					Raise ContinueNext;
				End If;
				--Vazeem@HSBC FCIS6.3 UAT/332 Start (These values are not getting set anywhere)
			Else
				dbg('Insde Else..........');
				pkgAllocationStructures.pkgUHTxnRecord.TransactionDate			:= pkgConsTblRec(EachRec.TransactionNumber).TransactionDate;
				pkgAllocationStructures.pkgUHTxnRecord.Ageingacrossdistributor	:= pkgConsTblRec(EachRec.TransactionNumber).Ageingacrossdistributor;
				pkgAllocationStructures.pkgUHTxnRecord.ReferenceNumber			:= pkgConsTblRec(EachRec.TransactionNumber).ReferenceNumber;
				pkgAllocationStructures.pkgUHTxnRecord.TransactionMode			:= pkgConsTblRec(EachRec.TransactionNumber).TransactionMode;
				pkgAllocationStructures.pkgUHTxnRecord.TransactionAmount		:= pkgConsTblRec(EachRec.TransactionNumber).TransactionCurrencyAmount;
				pkgAllocationStructures.pkgUHTxnRecord.ExchangeRateApplied		:= pkgConsTblRec(EachRec.TransactionNumber).ExchangeRateApplied;
				pkgAllocationStructures.pkgUHTxnRecord.AmountApplied			:= pkgConsTblRec(EachRec.TransactionNumber).AmountApplied;
				pkgAllocationStructures.pkgUHTxnRecord.TransactionType			:= pkgConsTblRec(EachRec.TransactionNumber).TransactionType;
				pkgAllocationStructures.pkgUHTxnRecord.AllotedFlag				:= pkgConsTblRec(EachRec.TransactionNumber).AllotedFlag;
				pkgAllocationStructures.pkgUHTxnRecord.GrossOrNet				:= pkgConsTblRec(EachRec.TransactionNumber).GrossOrNet;
				pkgAllocationStructures.pkgUHTxnRecord.PolicyNumber				:= pkgConsTblRec(EachRec.TransactionNumber).PolicyNumber;
				pkgAllocationStructures.pkgUHTxnRecord.ProvisionalFlag			:= pkgConsTblRec(EachRec.TransactionNumber).ProvisionalFlag;
				pkgAllocationStructures.pkgUHTxnRecord.settlementamtinfbccy		:= pkgConsTblRec(EachRec.TransactionNumber).settlementamtinfbccy;
				pkgAllocationStructures.pkgUHTxnRecord.ClearingDate				:= pkgConsTblRec(EachRec.TransactionNumber).ClearingDate;
				--Leela R / Vasuki A.N. on 23/Mar/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
				pkgAllocationStructures.pkgUHTxnRecord.PercentApplied         	:= pkgConsTblRec(EachRec.TransactionNumber).Percentapplied;
				pkgAllocationStructures.pkgUHTxnRecord.SettlementamtInFBCcy		:= pkgConsTblRec(EachRec.TransactionNumber).SettlementamtInFBCcy;
				pkgAllocationStructures.pkgUHTxnRecord.SettlementAmtInTxnCcy	:= pkgConsTblRec(EachRec.TransactionNumber).SettlementAmtInTxnCcy;
				--Leela R / Vasuki A.N. on 23/Mar/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
				/*Start Sathiss On 07-Sep-2016 For HSBC FCIS_12.1.0.1 - IUT2#323
				-- STOP code validations has to happen even when user chosen Confirm All to Yes as well
				*/

				--FDD_FCIS_12.4.0.0.0$HSBCHK_R9_Status Codes_V1 :: SAGAR :: 10-JAN-2019
				-- Added pkgValidateUHStopAcc_Custom pkg as moving standalone sfValidateUHStopAccount_Custom to pkg :: SAGAR :: 10-JAN-2019
				--IF 	NOT sfValidateUHStopAccount_Custom
				IF 	NOT pkgValidateUHStopAcc_Custom.sfValidateUHStopAccount_Custom
						(
					 	 ipUnitholderID    => pkgConsTblRec (EachRec.TransactionNumber).UnitholderID,
						 ipFundId          => pkgConsTblRec (EachRec.TransactionNumber).FundID,
						 ipTxnDate         => pkgConsTblRec (EachRec.TransactionNumber).TransactionDate,
						 ipCalledFrom      => 'REDCONF',
						 opErrorCode       => opErrorCode,
						 opErrorDesc       => opErrorDesc,
						 opRestriction     => opRestriction,
						 ipTransactionType => pkgConsTblRec(EachRec.TransactionNumber).TransactionType,
						 ipRefType         => pkgConsTblRec (EachRec.TransactionNumber).RefType,
						 ipComMode         => pkgConsTblRec (EachRec.TransactionNumber).CommunicationMode,
						 referenceNumber   => pkgConsTblRec (EachRec.TransactionNumber).ReferenceNumber   --FCIS_12.1.0.0.0$0$HSBCHK_R9 :: IUT :: #109 :: Chandra :: 12-Feb-19 :: changes 
						) 
				THEN
					Dbg ('Failed in pkgValidateUHStopAcc_Custom.sfValidateUHStopAccount_Custom when called from spFmgConfRedemption_h_Custom for transactionnumber= ' || pkgConsTblRec (EachRec.TransactionNumber).TransactionNumber);
				ELSE
					Dbg('opRestriction--->'||opRestriction);
					Dbg('opErrorCode--->'||opErrorCode);
					Dbg('opErrorDesc--->'||opErrorDesc);

					IF opRestriction = '0' THEN
						tErrorCode     := 'I-SUCCESS';
						tErrorDescription   := 'Stop account validations need not be done.';
						tErrorNumber   := 20056;
					
					ELSIF opRestriction = '1' THEN
						-- Error...
						tErrorCode     := opErrorCode;
						tErrorDescription   := opErrorDesc;
						tErrorNumber   := 20348;
						RAISE ContinueNext;
					END IF;
				END IF;
				/*End Sathiss On 07-Sep-2016 For HSBC FCIS_12.1.0.1 - IUT2#323*/
			--Vazeem@HSBC FCIS6.3 UAT/332 End
            End If;
            --Vazeem@HSBC Retro From AFS On 15-Feb-2006 Start
      --Anil@AFS FCIS5.10 Retro on 28-Feb-2005 Start >>
      dbg('to_date(EachRec.ConfirmationDate)' ||
                        EachRec.ConfirmationDate);
      dbg('pkgAllocationStructures.pkgUHTxnRecord.TransactionDate' ||
                        pkgAllocationStructures.pkgUHTxnRecord.TransactionDate);
		--Pradeep Saklani : CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches : IUT Fix : 17-April-2015 Start
      /*IF to_date(EachRec.ConfirmationDate, 'MM/DD/YYYY') <
         pkgAllocationStructures.pkgUHTxnRecord.TransactionDate THEN*/
		 IF to_date(EachRec.ConfirmationDate) <
         pkgAllocationStructures.pkgUHTxnRecord.TransactionDate THEN
		 --Pradeep Saklani : CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches : IUT Fix : 17-April-2015 End
        --dbg('tTxnDate: ' || tTxnDate);
        dbg('EachRec.ConfirmationDate : ' ||to_date(EachRec.ConfirmationDate, 'MM/DD/YYYY'));
        dbg('pkgAllocationStructures.pkgUHTxnRecord.TransactionDate : ' ||pkgAllocationStructures.pkgUHTxnRecord.TransactionDate);
        dbg('TxnDate: ' ||pkgAllocationStructures.pkgUHTxnRecord.TransactionDate);
				tErrorCode := 'E-TXNSETLDATE';
				tErrorDescription := 'Settlement Date cannot be less than Transaction Date';
				tErrorNumber := 24593;
				Raise ContinueNext;
		    END IF;
		    --Vazeem@HSBC Retro From AFS On 15-Feb-2006 End
		    dbg('Before conf select');

            --Raman Starts Changes on 05-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
            dbg('ipTransactionNumber = '||ipTransactionNumber);
            tSpResultTblRec.ErrorCode   := 'I-SUCCESS';
            tSpResultTblRec.ErrorNumber := 20056;
            tSpResultTblRec.Description := 'Activity Completed Successfully';

            dbg('Before Collecting Data into pkgTxnInformation');
            If pkgConsTblRec.Exists(EachRec.TransactionNumber) Then
                dbg('Transaction Number exists in pkgConsTblRec');
                pkgSettlementProcess.pkgTxnInformation.TransactionNumber        := pkgConsTblRec(EachRec.TransactionNumber).TransactionNumber;
                pkgSettlementProcess.pkgTxnInformation.ReferenceNumber          := pkgConsTblRec(EachRec.TransactionNumber).ReferenceNumber;
                pkgSettlementProcess.pkgTxnInformation.UnitholderID             := pkgConsTblRec(EachRec.TransactionNumber).UnitholderID;
                pkgSettlementProcess.pkgTxnInformation.TransactionDate          := pkgConsTblRec(EachRec.TransactionNumber).TransactionDate;
                pkgSettlementProcess.pkgTxnInformation.Fundid                   := pkgConsTblRec(EachRec.TransactionNumber).fundid;
                pkgSettlementProcess.pkgTxnInformation.TransactionCurrency      := pkgConsTblRec(EachRec.TransactionNumber).TransactionCurrency;
                pkgSettlementProcess.pkgTxnInformation.TransactionMode          := pkgConsTblRec(EachRec.TransactionNumber).TransactionMode;
                pkgSettlementProcess.pkgTxnInformation.Sourceid                 := pkgConsTblRec(EachRec.TransactionNumber).Sourceid ;
                pkgSettlementProcess.pkgTxnInformation.TransactionCurrencyAmount:= pkgConsTblRec(EachRec.TransactionNumber).TransactionCurrencyAmount;
                pkgSettlementProcess.pkgTxnInformation.ExchangeRateApplied      := pkgConsTblRec(EachRec.TransactionNumber).ExchangeRateApplied;
                pkgSettlementProcess.pkgTxnInformation.AmountApplied            := pkgConsTblRec(EachRec.TransactionNumber).AmountApplied;
                pkgSettlementProcess.pkgTxnInformation.TransactionType          := pkgConsTblRec(EachRec.TransactionNumber).TransactionType;
                pkgSettlementProcess.pkgTxnInformation.AllotedFlag              := pkgConsTblRec(EachRec.TransactionNumber).AllotedFlag;
                pkgSettlementProcess.pkgTxnInformation.GrossOrNet               := pkgConsTblRec(EachRec.TransactionNumber).GrossOrNet;
                pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy    := pkgConsTblRec(EachRec.TransactionNumber).SettlementAmtinTxnCcy;
                pkgSettlementProcess.pkgTxnInformation.PolicyNumber             := pkgConsTblRec(EachRec.TransactionNumber).PolicyNumber;
                pkgSettlementProcess.pkgTxnInformation.ProvisionalFlag          := pkgConsTblRec(EachRec.TransactionNumber).ProvisionalFlag;
                pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy     := pkgConsTblRec(EachRec.TransactionNumber).Settlementamtinfbccy;
                pkgSettlementProcess.pkgTxnInformation.ClearingDate             := pkgConsTblRec(EachRec.TransactionNumber).ClearingDate;
                --pkgSettlementProcess.pkgTxnInformation.FundBaseCurrency         := EachRec.FundBaseCurrency; --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade commented as of now
                --Raman Starts Changes on 27-06-2006 For FCIS6.3-ITR2-SCF#58
                --CommunicationMode and RefType values are not populated which is Used in pkgAllocRedSwitchFns.sfFmgConfRedemption
                pkgAllocationStructures.pkgUHTxnRecord.RefType                  := pkgConsTblRec(EachRec.TransactionNumber).RefType;
                pkgAllocationStructures.pkgUHTxnRecord.Communicationmode        := pkgConsTblRec(EachRec.TransactionNumber).Communicationmode;
                --Raman Ends Changes on 27-06-2006 For FCIS6.3-ITR2-SCF#58
                --Raman Ends Changes on 20-06-2006-HSBC-ITR1-SCF#373-If Confirm All is not Selected then

                dbg('After Collecting Data into pkgTxnInformation >> Transaction is Collected in Plsql Record Type');
            Else
                dbg('Transaction is not found in pkgConsTblRec');
                pkgSettlementProcess.pkgTxnInformation.TransactionNumber        := pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber;
                pkgSettlementProcess.pkgTxnInformation.ReferenceNumber          := pkgAllocationStructures.pkgUHTxnRecord.ReferenceNumber;
                pkgSettlementProcess.pkgTxnInformation.UnitholderID             := pkgAllocationStructures.pkgUHTxnRecord.UnitHolderID;
                pkgSettlementProcess.pkgTxnInformation.TransactionDate          := pkgAllocationStructures.pkgUHTxnRecord.TransactionDate;
                pkgSettlementProcess.pkgTxnInformation.Fundid                   := pkgAllocationStructures.pkgUHTxnRecord.fundid;
                pkgSettlementProcess.pkgTxnInformation.TransactionCurrency      := pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency;
                pkgSettlementProcess.pkgTxnInformation.TransactionMode          := pkgAllocationStructures.pkgUHTxnRecord.TransactionMode;
                pkgSettlementProcess.pkgTxnInformation.Sourceid                 := pkgAllocationStructures.pkgUHTxnRecord.Sourceid;
                pkgSettlementProcess.pkgTxnInformation.TransactionCurrencyAmount:= pkgAllocationStructures.pkgUHTxnRecord.TransactionAmount;
                pkgSettlementProcess.pkgTxnInformation.ExchangeRateApplied      := pkgAllocationStructures.pkgUHTxnRecord.ExchangeRateApplied;
                pkgSettlementProcess.pkgTxnInformation.AmountApplied            := pkgAllocationStructures.pkgUHTxnRecord.AmountApplied;
                pkgSettlementProcess.pkgTxnInformation.TransactionType          := pkgAllocationStructures.pkgUHTxnRecord.TransactionType;
                pkgSettlementProcess.pkgTxnInformation.AllotedFlag              := pkgAllocationStructures.pkgUHTxnRecord.AllotedFlag;
                pkgSettlementProcess.pkgTxnInformation.GrossOrNet               := pkgAllocationStructures.pkgUHTxnRecord.GrossOrNet;
                pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy    := pkgAllocationStructures.pkgUHTxnRecord.SettlementAmtinTxnCcy;
                pkgSettlementProcess.pkgTxnInformation.PolicyNumber             := pkgAllocationStructures.pkgUHTxnRecord.PolicyNumber;
                pkgSettlementProcess.pkgTxnInformation.ProvisionalFlag          := pkgAllocationStructures.pkgUHTxnRecord.ProvisionalFlag;
                pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy     := pkgAllocationStructures.pkgUHTxnRecord.settlementamtinfbccy;
                pkgSettlementProcess.pkgTxnInformation.ClearingDate             := pkgAllocationStructures.pkgUHTxnRecord.ClearingDate;
               -- pkgSettlementProcess.pkgTxnInformation.FundBaseCurrency         := pkgAllocationStructures.pkgAllocFndRulesRecord.FundBaseCurrency; --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade To Do(change when fundbase currency added in pkgSettlementProcess.pkgTxnInformation)
			   --fundbase currency is handled in custom pkg pkgSettlementProcess_h_Custom by salonee
                dbg('After Collecting Data into pkgTxnInformation >> Transaction is not Collected in Plsql Record Type');
            End If;
		--Maruthi@HSBC FCIS6.5 UAT/1175-Starts 02-07-07
		--Transaction shall move to Confirmed Allotted status if Confirm Redemption is run and FSD is not reached :: Jesmin :: Starts
		--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint14:: UKTA-7110 - Internal Fix :: Jesmin :: 03-May-2019 :: Starts
		/*spcmncheckclientctry('UKTXNSTATUS',tUKTxnStatus,PkgGlobal.ModuleID);		
		IF pkgAllocationStructures.pkgUHTxnRecord.TransactionType = '03' AND pkgAllocationStructures.pkgUHTxnRecord.RefType <> 'PS' AND tUKTxnStatus <> 0 THEN
			Dbg('tSettlementDueDate==>'||tSettlementDueDate);
			IF tSettlementDueDate IS NULL THEN 
				BEGIN
					SELECT COUNT(*) 
					INTO tUKTxnCount
					FROM (SELECT max(SettlementDueDate) AS SettlementDueDate
							FROM TxnSettlementTbl a,ConsolidatedTxnTbl_Custom c
							WHERE a.TransactionNumber = c.TransactionNumber
							AND a.TransactionNumber = 	pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber
							AND c.Renunciation 		= 	'R'
							AND a.SettlementStatus NOT IN ('R','RS'))
					WHERE SettlementDueDate >pkgGlobal.AppDate;
				EXCEPTION 
					WHEN NO_DATA_FOUND THEN 
						Dbg('Invalid Transaction==>'|| SQLERRM);
					WHEN OTHERS THEN 
						Dbg('Error in fetching txn from consolidatedtxntbl==>'||SQLERRM);
				END;
				IF tUKTxnCount <> 0 THEN 
					Dbg('Jessssss!!!!');
					tErrorCode        := 'E-SETTLEDATECHK';
					tErrorDescription := 'Settlement Due Date is not reached';
					tErrorNumber      := 24593;
					Raise ContinueNext;
				END IF;
			ELSE
				IF tSettlementDueDate> ipAppDate THEN 
					Dbg('Jessssss2!!!!');
					tErrorCode        := 'E-SETTLEDATECHK';
					tErrorDescription := 'Settlement Due Date is not reached';
					tErrorNumber      := 24593;
					Raise ContinueNext;
				END IF;
			END IF;
		END IF;*/
		--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint14:: UKTA-7110 - Internal Fix :: Jesmin :: 03-May-2019 :: Ends
		--Transaction shall move to Confirmed Allotted status if Confirm Redemption is run and FSD is not reached :: Jesmin :: Ends
		If pkgallocstructures_custom.pkHSBCSpecific <> 0 Then
		--Maruthi@HSBC FCIS6.5 	  UAT/1359--Starts 27-Nov-07
		  pkgCmnData.spCmnCheckClientCtry('BULKUPDATEREDS',tBulkUpdateREDS,ipModuleID);
		  dbg('tBulkUpdateREDS'||tBulkUpdateREDS);
		  If tBulkUpdateREDS <>0 then
		--Maruthi@HSBC FCIS6.5 	  UAT/1359--Ends 27-Nov-07
			dbg('p3-pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber'||pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber);
			select count(*) into tcount
			from TxnSettlementtbl
			where transactionnumber = pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber
			and settlementstatus ='N'
			and exists (select 1 from
							consolidatedtxntbl
						where
							transactionnumber=pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber
							and txnmodified=0);
			--FCIS_14.6.0.0.0$HSBCMINT :: HSSIS-30666 :: Mohan Sarma :: 07-July-2023 :: STARTS
			DBG('tAutoSettleSwitch '|| tAutoSettleSwitch);
			tAutoSettleSwitch := NULL;
			--FCIS_14.6.0.0.0$HSBCMINT :: HSSIS-30666 :: Mohan Sarma :: 07-July-2023 :: ENDS
			dbg('tcount'||tcount);
			If tcount =1 then

				--Vipul@HSBC FCIS 6.5 on 09-09-2009 PROD\2125 Start
				/*
				Select paymentCurrency into tPaymentCurrency
				From Txnsettlementtbl
				where transactionnumber = pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber
				and settlementstatus ='N' and rownum =1;
				*/
				Select paymentCurrency , SettlementDueDate,PaymentDate,AutoSettlement
				into tPaymentCurrency , tSettlementDueDate,tPaymentDate,tAutoSettlement
				From Txnsettlementtbl
				where transactionnumber = pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber
				and settlementstatus ='N' and rownum =1;
				--Vipul@HSBC FCIS 6.5 on 09-09-2009 PROD\2125 End

				dbg('tPaymentCurrency'||tPaymentCurrency);
				dbg('EachRec.FundBaseCurrency'||EachRec.FundBaseCurrency);
				dbg('pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy'||pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy);
				dbg('pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency'||pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency);
              --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
              spCmnCheckClientCtry('REDCONFPAIDDT',
                                   tREDCONFPAIDDT,
                                   ipmoduleid);
              dbg('tREDCONFPAIDDT' || tREDCONFPAIDDT);
              If tREDCONFPAIDDT <> 0 Then
                If ipAppDate >= tSettlementDueDate Then
                  tPaidDate := ipAppDate;
                Else
                  tPaidDate := tSettlementDueDate;
                End If;

                If tPaidDate <> EachRec.PaidDate Then
					tTempDate := EachRec.PaidDate;
                Else
					tTempDate := tPaidDate;
                End If;

                --If Paid Date is overridden in the frontend then
                dbg('EachRec.PaidDate'||EachRec.PaidDate);
                dbg('tSettlementDueDate '||tSettlementDueDate);
                If EachRec.PaidDate < tSettlementDueDate Then
                  dbg('Paid Date cannot be less than Settlement Due Date');
                  tErrorCode        := 'E-SETLPAIDDTE';
                  tErrorDescription := 'Paid Date cannot be less than Settlement Due Date';
                  tErrorNumber      := 24593;
                  -- Introduce the above in the ERRORMSGTBL
                  --tErrorCode        := 'E-TXNSETLDATE';
                  --tErrorDescription := 'Settlement Date cannot be less than Transaction Date';
                  --tErrorNumber      := 24593;
                  Raise ContinueNext;
                End If;

                If EachRec.PaidDate IS NULL Then
					dbg('Paid Date cannot be null');
					tErrorCode        := 'E-NULLPAIDDTE';
					tErrorDescription := 'Paid Date cannot be null';
					tErrorNumber      := 24593;
					-- Introduce the above in the ERRORMSGTBL
					Raise ContinueNext;
                End If;

                -- Praveen UAT/5209 - Start
                If tREDCONFCCYCHECK=2 Then
					spCmnCheckClientCtry('REDCONFCCYCHECK', tREDCONFCCYCHECK,ipmoduleid);
				End If;

				If tREDCONFCCYCHECK <> 0 Then
					tCCYCHECK:='Y';
					tEntityId:=EachRec.TransactionCurrency;
				Else
					tCCYCHECK:='F';
					tEntityId:=EachRec.FundID;
				End If;
                -- Praveen UAT/5209 - End
				If sfFmgIsHoliday(TO_CHAR(tTempDate,'DD-MON-YYYY'),tEntityId,tCCYCHECK) THEN
					dbg('Error in holiday check , rolling back:');
					tErrorCode        := 'E-HOLDAT';
					tErrorDescription := 'The date entered is a Holiday';
					tErrorNumber      := 23716;
					Raise ContinueNext;
				End If;

              Else
                dbg('EachRec.ConfirmationDate'||EachRec.ConfirmationDate);
				dbg('tSettlementDueDate'||tSettlementDueDate);
				tPaidDate := nvl(EachRec.ConfirmationDate,
                                 tSettlementDueDate);
                -- Praveen UAT/5234 - Start
				dbg('EachRec.PaidDate'||EachRec.PaidDate);
				dbg('tPaidDate'||tPaidDate);
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #297 :: Thulasiram.s ::21-Sep-2016 - Start removed these lines as there is no reason for addition - 
				/*If tPaidDate <> EachRec.PaidDate Then
					tTempDate := EachRec.PaidDate;
                Else*/
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #297 :: Thulasiram.s ::21-Sep-2016 - End
				tTempDate := tPaidDate;
				--End If; --FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #297 :: Thulasiram.s ::21-Sep-2016 - Start
                -- Praveen UAT/5234 - End
              End If;
              --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
	     			-- Code merging of sprint 36-40  start
				--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint36 :: UKTA-15697  :: Sri Tatini :: 05-Mar-2020 :: Starts
				spcmncheckclientctry('UKTXNSTATUS',tUKTxnStatus,PkgGlobal.ModuleID);
				Dbg('tUKTxnStatus'||tUKTxnStatus);
				Dbg('pkgSettlementProcess.pkgTxnInformation.TransactionDate'||pkgSettlementProcess.pkgTxnInformation.TransactionDate);
				--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint36 :: UKTA-15697  :: Sri Tatini :: 05-Mar-2020 :: Ends
				-- Code merging of sprint 36-40  end
				
				--FCIS_14.6.0.0.0$HSBCMINT :: Sprint8.3 :: GLOBALTA-18648:: Vipul Sinha:: 24-Nov-2022 :: Starts
				BEGIN
					SELECT   AmcID
					INTO   tAmcId
					FROM   FundDemographicsTbl
					WHERE   FundID     =  EachRec.FundID
					AND   LatestRule   <> 0;
			  
					pkgCustomUtils_Custom.spCmnCheckClientCtryAMC ('CONFREDPRESDD',tAMCID,tConfRedPreSdd);
				EXCEPTION
				WHEN OTHERS THEN
					DBG('Error while fetching CheckClientCtryAMC for CONFREDPRESDD: '||SQLCODE||'-'||SQLERRM);
					tConfRedPreSdd := 0;
				END;
				--FCIS_14.6.0.0.0$HSBCMINT :: Sprint8.3 :: GLOBALTA-18648:: Vipul Sinha:: 24-Nov-2022 :: Ends
				
				If tPaymentCurrency = EachRec.FundBaseCurrency then
					Update txnsettlementtbl set
						--Tanu Shree :: FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT1#559 :: 12-Dec-2017 :: Start
						--PaymentAmount = pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy,
						PaymentAmount = pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy - NVL(BankCharges,0),
						--Tanu Shree :: FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT1#559 :: 12-Dec-2017 :: End
						PaymentFBCtxnAmount = pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy,
						PaymentAlternateAmount =pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy,
						--Binoy hsbc temp
						--paiddate =EachRec.ConfirmationDate,
                     --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
                     --paiddate =nvl(EachRec.ConfirmationDate,tSettlementDueDate),
                     --FCIS_14.6.0.0.0$HSBCMINT :: Sprint8.3 :: GLOBALTA-18648:: Vipul Sinha:: 24-Nov-2022 :: Starts
						--paiddate = tTempDate,
						paiddate = DECODE(tConfRedPreSdd,
						                  0,
										  tTempDate,
										  CASE
										  WHEN tTempDate > Settlementduedate THEN
											tTempDate
									      ELSE
											Settlementduedate
									      END),
						--FCIS_14.6.0.0.0$HSBCMINT :: Sprint8.3 :: GLOBALTA-18648:: Vipul Sinha:: 24-Nov-2022 :: Ends
                     --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
                     --Binoy hsbc temp
						settlementstatus ='S',
						Checkstatus='C',
						LastModifiedUser =ipMakerID,
						LastModifiedDate =ipAppDate
						-- Code merging of sprint 36-40  start
						--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint36 :: UKTA-15697  :: Sri Tatini :: 05-Mar-2020 :: Starts
						/*
						Defaulting Cheque details to dummy values to skip kernel validation which prevents any modification including reversing
						and adding a new settlement record on cheque mode txn at 'Transaction Complete' status when there are no Cheque details.
						Using existing UKTXNSTATUS client ctry as this is what impacts all the settlement enhancements for UK 
						*/
						,CHEQUEDATE = Case 
										when CHEQUEDATE is null And tUKTxnStatus <> 0 And PaymentMode = 'Q' Then 
											Nvl(pkgSettlementProcess.pkgTxnInformation.TransactionDate,tTempDate)
										Else 
											CHEQUEDATE
									  End  
						,CHEQUENUMBER = Case 
											When CHEQUENUMBER is null And tUKTxnStatus <> 0 And PaymentMode = 'Q' Then 
												'999999'
											Else 
												CHEQUENUMBER
										End 
						--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint36 :: UKTA-15697  :: Sri Tatini :: 05-Mar-2020 :: Ends
						-- Code merging of sprint 36-40  end
					where transactionnumber = pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber
					and settlementstatus ='N'
					--Maruthi@HSBC FCIS 6.5 UAT/1231 -Starts 25-07-07
					--and paymentstatus = 'C'
					and paymentstatus <> 'I'
					--Maruthi@HSBC FCIS 6.5 UAT/1231 -Ends 25-07-07					
					--Tanu Shree :: FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT1#559 :: 12-Dec-2017 :: Start
					 --and (nvl(PaymentAmount,0)=0 or PaymentAmount = pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy);
					 and (nvl(PaymentAmount,0)=0 or PaymentAmount = pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy - NVL(BankCharges,0));
					 --Tanu Shree :: FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT1#559 :: 12-Dec-2017 :: End
					dbg('rowsupdated '||sql%rowcount);
				--Harini@HSBC FCIS6.5 CR-2407 Start
				Else
					dbg('inside txnccy loop '||'Pkgclientctrystructures.pkHSBCDefaultPymt '||Pkgclientctrystructures_Custom.pkHSBCDefaultPymt);

					Update txnsettlementtbl set
						--Tanu Shree :: FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT1#559 :: 12-Dec-2017 :: Start
						--PaymentAmount = pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy,
						PaymentAmount = pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy - NVL(BankCharges,0),
						--Tanu Shree :: FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT1#559 :: 12-Dec-2017 :: End
						-- Praveen HSBC UAT/3396 - Start
						-- If settlementAt txn Base Ccy, then FBCtxnAmount = AmtinTxnCcy
						-- If settlementAt Fund Base Ccy, then FBCtxnAmount = amtinfbccy
						--PaymentFBCtxnAmount = pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy,
						--PaymentAlternateAmount =pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy,
						--PaymentFBCtxnAmount = decode(SettlementAt,'FBC',pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy,pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy),
						PaymentFBCtxnAmount = Case SettlementAt When 'FBC' Then pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy Else pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy End,
						--PaymentAlternateAmount =decode(SettlementAt,'FBC',pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy,pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy),
						PaymentAlternateAmount =Case SettlementAt When 'FBC' Then pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy Else pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy End,
						-- Praveen HSBC UAT/3396 - Start
						--Binoy hsbc temp
						--paiddate =EachRec.ConfirmationDate,
                     --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
                     --paiddate =nvl(EachRec.ConfirmationDate,tSettlementDueDate),
                     --FCIS_14.6.0.0.0$HSBCMINT :: Sprint8.3 :: GLOBALTA-18648:: Vipul Sinha:: 24-Nov-2022 :: Starts
					 --paiddate = tTempDate,
					 paiddate = DECODE(tConfRedPreSdd,
					                   0,
									   tTempDate,
									   CASE
									   WHEN tTempDate > Settlementduedate THEN
										tTempDate
									   ELSE
										Settlementduedate
									   END),
					 --FCIS_14.6.0.0.0$HSBCMINT :: Sprint8.3 :: GLOBALTA-18648:: Vipul Sinha:: 24-Nov-2022 :: Ends
                     --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
                     --Binoy hsbc temp
						settlementstatus ='S',
						Checkstatus='C',
						LastModifiedUser =ipMakerID,
						LastModifiedDate =ipAppDate
						-- Code merging of sprint 36-40  start
						--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint36 :: UKTA-15697  :: Sri Tatini :: 05-Mar-2020 :: Starts
						,CHEQUEDATE = Case 
										when CHEQUEDATE is null And tUKTxnStatus <> 0 And PaymentMode = 'Q' Then 
											Nvl(pkgSettlementProcess.pkgTxnInformation.TransactionDate,tTempDate)
										Else 
											CHEQUEDATE
									  End  
						,CHEQUENUMBER = Case 
											When CHEQUENUMBER is null And tUKTxnStatus <> 0 And PaymentMode = 'Q' Then 
												'999999'
											Else 
												CHEQUENUMBER
										End 
						--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint36 :: UKTA-15697  :: Sri Tatini :: 05-Mar-2020 :: Ends
						-- Code merging of sprint 36-40  end
						where transactionnumber = pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber
						and settlementstatus ='N'
						and paymentstatus <> 'I'
						--Vijay@Hsbc FCIS6.5 UAT/2491 On 19-Jul-2010 Start
						--and (nvl(PaymentAmount,0)=0 or PaymentAmount = pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy)
						--Tanu Shree :: FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT1#559 :: 12-Dec-2017 :: Start
						--and (nvl(PaymentAmount,0)=0 or PaymentAmount = pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy)
						and (nvl(PaymentAmount,0)=0 or PaymentAmount = pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy - NVL(BankCharges,0))
						--Tanu Shree :: FCIS_12.4.0.0.0$HSBCHK_R5 :: IUT1#559 :: 12-Dec-2017 :: End
						--Vijay@Hsbc FCIS6.5 UAT/2491 On 19-Jul-2010 Ends
						--Binoy HSBC UAT/3207 - Why checking of HSBCDefaultpayment client ctry
						--and ((Paymentcurrency = pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency) And (Pkgclientctrystructures.pkHSBCDefaultPymt <> 0 ));
						and (Paymentcurrency = pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency);
						--Binoy HSBC UAT/3207 - Why checking of HSBCDefaultpayment client ctry;
						dbg('rowsupdated '||sql%rowcount);
				--Harini@HSBC FCIS6.5 CR-2407 End

				End if;
				--Vipul@HSBC FCIS 6.5 on 09-09-2009 PROD\2125 Start
				If pkgAllocationStructures.pkgUHTxnRecord.TransactionType = '03' and pkgAllocationStructures.pkgUHTxnRecord.RefType = 'PS' Then

					Begin

						Select transactionnumber ,fundid ,transactiondate
						Into tSubscriptionTransaction,tSubFundIDForSettlement,tSubscriptionTxnDate
						From ConsolidatedTxnTbl
						Where ReferenceNumber = pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber
						AND TransactionType = '02'
						AND RefType = 'PS'
						AND OldTransactionNumber IS NULL;
					Exception
						When NO_DATA_FOUND Then
						dbg('The Pseudo switch transaction has not been generated till now');
						NULL;
					End;
					dbg('tSubscriptionTransaction'||tSubscriptionTransaction);
					dbg('tSubFundIDForSettlement'||tSubFundIDForSettlement);


					If tSubFundIDForSettlement IS NOT NULL THEN
						Begin
                            --FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
							--Select NVL(Otherinfo8,'N')
							SELECT NVL(DefaultPaymentDetlSwitchOutFnd,'N')
							Into tDefaultSettlmentDet
							--From FundAddinfotbl
							FROM FundCustomInfoTbl_Custom
							--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: End
							Where Fundid = tSubFundIDForSettlement
							--nagaraju b hsbc start on 25-Feb-2016
							--And AuthType = 'A'
							--And Auth_Stat ='A'--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018
							--nagaraju b hsbc End on 25-Feb-2016
							And RuleeffectiveDate = ( Select Max(RuleeffectiveDate)
										              From FundDemographicsTbl
										              Where FundID = tSubFundIDForSettlement
										              And Ruleeffectivedate <= tSubscriptionTxnDate
										              --nagaraju b hsbc start on 25-Feb-2016
										              --And AuthType = 'A');
													  --Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
										              --And auth_stat = 'A'
													  AND ONCE_AUTH ='Y' AND RECORD_STAT ='O' );
										              --Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
													  --nagaraju b hsbc End on 25-Feb-2016


						Exception
							When NO_DATA_FOUND Then
								tDefaultSettlmentDet := 'N';
						End;
					End if;
					dbg('tDefaultSettlmentDet'||tDefaultSettlmentDet);
					If tDefaultSettlmentDet = 'Y' Then

                Update TxnSettlementTbl
                --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
                --Set PaidDate = EachRec.ConfirmationDate ,
                   Set PaidDate = tTempDate,
                       --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
							SettlementDueDate = tSettlementDueDate,
							PaymentDate = tPaymentDate,
							AutoSettlement = tAutoSettlement
							Where Transactionnumber = tSubscriptionTransaction
							--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  Start  on 25-Feb-2016
							--And AUTHREJECTSTATUS = 'A';
							And Auth_Stat = 'A';
							--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End  on 25-Feb-2016

					End if;

				End if;
				--Vipul@HSBC FCIS 6.5 on 09-09-2009 PROD\2125 End
				--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Auto settlement of the switch in leg  : sai kumar/Dinesh :: 23-Jun-2011 :: Start
				dbg('1');
				dbg('pkgAllocationStructures.pkgAllocFndRulesRecord.AMCID'||pkgAllocationStructures.pkgAllocFndRulesRecord.AMCID);
				dbg('pkgAllocationStructures.pkgUHTxnRecord.Fundid'||pkgAllocationStructures.pkgUHTxnRecord.Fundid);

				BEGIN
						select 	Nvl(a.autosettleswitch,'N')
						into	tAutoSettleSwitch
						from 	Entitybasetbl a, Funddemographicstbl b
						where	a.EntityId = pkgAllocationStructures.pkgAllocFndRulesRecord.AMCID
						and 	a.entitytype = 'M'
						and 	b.fundid =  pkgAllocationStructures.pkgUHTxnRecord.Fundid
						and 	b.latestrule <> 0
						and 	b.fundenabled <> 0;

					dbg('tAutoSettleSwitch'||''||tAutoSettleSwitch);


				EXCEPTION
					WHEN OTHERS THEN
						tAutoSettleSwitch      	:= 'N';
						tErrorCode		:= 'E-SQLERR';
						tErrorDescription	:=  SubStr(SQLERRM,1,255);
						tErrorNumber		:=  90189 ;

				END;


				Begin
					Select transactionnumber
					Into tSubscriptionTxnNum
					From ConsolidatedTxntbl
					Where ReferenceNumber = pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber
					AND TransactionType = '02'
					AND RefType = 'PS'
					AND OldTransactionNumber IS NULL;
					dbg('tSubscriptionTxnNum'||''||tSubscriptionTxnNum);
				Exception
					When NO_DATA_FOUND Then
					dbg('The Pseudo switch Subscription  transaction Number has not been generated ');
					NULL;
					When Others Then
					--FCIS_12.4.0.0.0$HSBCHK_R16 - Praveena :: Sonar Changes STARTS
					   Dbg('Line @  	' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
					--NULL;					
					--FCIS_12.4.0.0.0$HSBCHK_R16 - Praveena :: Sonar Changes ends
				End;

			End if;
		  --Maruthi@HSBC FCIS 6.5  UAT/1359 Starts 27-Nov-07
		  End if;
		  --Maruthi@HSBC FCIS 6.5  UAT/1359 Ends 27-Nov-07
		End if;
		--Maruthi@HSBC FCIS6.5 UAT/1175-Starts 02-07-07

            dbg('Before pkgSettlementProcess.sfCheckSettlementStatus');

            -- Praveen HSBC UAT/3367 - Start
            dbg('If process from Mini EOD and Auto Settle at AMC level OFF, skip settlement');
            dbg('tOnline : ' || tOnline);
    		--Vipul@HSBC FCIS6.5 On 28-Sep-2011 PROD/3389 Start
            spCmnCheckClientCtry('BERMUDASPECIFIC', tBERMUDASPECIFIC,ipmoduleid);
    		IF tBERMUDASPECIFIC = 0 THEN
            --Vipul@HSBC FCIS6.5 On 28-Sep-2011 PROD/3389 End
				-- Praveen HSBC UAT/3396 - Start
				-- 1 - MiniEOD
				-- Normal redmption - Not Allowed irrespective of Auto Settle Flag
				-- PS - Allowed if AutoSettleSwitch = yes
				-- 2 - Thru Screen(tOnline > 0) - Both Allowed
				--IF tAutoSettleSwitch = 'N' AND nvl(tOnline,0) = 0 THEN
         dbg('tAutoSettleSwitch '||tAutoSettleSwitch);
         dbg('pkgAllocationStructures.pkgUHTxnRecord.RefType '||pkgAllocationStructures.pkgUHTxnRecord.RefType);
			--	IF ((tAutoSettleSwitch = 'N' Or pkgAllocationStructures.pkgUHTxnRecord.RefType = '03') AND nvl(tOnline,0) = 0) THEN
      				--CRF2820-04/FEB/2014 Ajay Varma R-Starts
				-- Praveen UAT/4673 - Start
				-- Confirm Redemption is scheduled in MIni-EOD for LUX
				-- ipConfirmAll will be 1
				-- System should settle Redemptions only thru Online Screen
				-- IF ((tAutoSettleSwitch = 'N' Or pkgAllocationStructures.pkgUHTxnRecord.RefType = '03') AND nvl(tOnline,0) = 0) AND ipConfirmAll  <> 1 THEN
				IF ((tAutoSettleSwitch = 'N' Or pkgAllocationStructures.pkgUHTxnRecord.RefType = '03' OR ipConfirmAll = 1) AND nvl(tOnline,0) = 0) THEN
				-- Praveen UAT/4673 - End
      				--CRF2820-04/FEB/2014 Ajay Varma R-Ends
        				
        				Raise ContinueNext;
				END IF;
				-- Praveen HSBC UAT/3396 - End
				-- Praveen HSBC UAT/3367 - End
			--Vipul@HSBC FCIS6.5 On 28-Sep-2011 PROD/3389 Start
			END IF;
			--Vipul@HSBC FCIS6.5 On 28-Sep-2011 PROD/3389 End

            If pkgSettlementProcess.sfCheckSettlementStatus(    pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber,
                                                                tSpResultTblRec.ErrorCode,
                                                                tSpResultTblRec.ErrorNumber,
                                                                tSpResultTblRec.Description,
                                                                tSpResultTblRec.ProcedureName
                                                                --Jayita start changes for FCIS6.5 ITR1 SCF#120
                                                                ,ipModuleID
                                                                --Jayita end changes for FCIS6.5 ITR1 SCF#120
                                                                )
            Then
            	blnSettleTxn    := True;
            	dbg('blnSettleTxn is set to true');
		    Else
                blnSettleTxn    := False;
                dbg('blnSettleTxn is set to false');
            End If;
            --If (blnSettleTxn And pkgAllocationStructures.pkgUHTxnRecord.TransactionType = '03' and pkgAllocationStructures.pkgUHTxnRecord.RefType = 'PS' And tAutoSettleSwitch <> 'N' And tSettlementDueDate > ipAppDate) Then
            -- Praveen UAT/4947 - Start
            -- HSBC Lux is allowed to confirm redemptions even before settlement due date
            -- Hence commenting below validation for Lux
			--FCIS_14.5.0.0.0$HSBCHK_Sprint5.5:: GLOBALTA-9418:: Mohan Sarma :: 22-Mar-2022 ::  STARTS
			-- Commenting because to enable only CONFREDPRESDD
            --spCmnCheckClientCtry('LUXSPECIFIC',tLuxSpecific,ipModuleID);
		--	Dbg('tLuxSpecific value ==> '||tLuxSpecific);*/
			--FCIS_14.5.0.0.0$HSBCHK_Sprint5.5:: GLOBALTA-9418:: Mohan Sarma :: 22-Mar-2022 ::  ENDS
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_13 :: BSTA-7473 :: Bidisha :: 14-Dec-2020 :: Starts
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_13 :: BSTA-7473 :: Bidisha :: 14-Dec-2020 :: Starts
			-- Settlement is failing when Settlement Due Date > App Date
			-- for AUTOSETTSWOUT enabled case, settlement has to go through
			BEGIN
				SELECT 	AMCID
				INTO 	tAMCID
				FROM 	FundDemographicsTbl
				WHERE 	FundID 		= pkgAllocationStructures.pkgUHTxnRecord.Fundid
				AND 	Once_Auth 	= 'Y'
				AND 	Record_Stat = 'O'
				AND 	LatestRule 	<> 0
				;
				pkgCustomUtils_Custom.spCmnCheckClientCtryAMC ('AUTOSETTSWOUT',tAMCID,tAUTOSETTSWOUT);
				--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  STARTS
				pkgCustomUtils_Custom.spCmnCheckClientCtryAMC ('CONFREDPRESDD',tAMCID,tConfRedPreSdd);
				--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  ENDS
				EXCEPTION
				WHEN NO_DATA_FOUND THEN
					tAUTOSETTSWOUT := 0;
					--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  Starts
					tConfRedPreSdd := 0;
					--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  ENDS
				WHEN OTHERS THEN
					tAUTOSETTSWOUT := 0;
					--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  Starts
					tConfRedPreSdd := 0;
					--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  ENDS
			END;
			Dbg ('tAMCID : ' || tAMCID);
			Dbg ('tAUTOSETTSWOUT : ' || tAUTOSETTSWOUT);
			--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  STARTS
			Dbg ('tConfRedPreSdd : ' || tConfRedPreSdd);
			--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  ENDS
            --IF tLuxSpecific = 0 THEN
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_38 :: Internal fix ::Malar ::25Nov2021 Start :: Reversing the changes to previous code as this need to be common for all 03 transactions
			--IF tLuxSpecific = 0 AND tAUTOSETTSWOUT = 0 THEN
			--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  STARTS
			--Below condition has been added to allow redemption confirmation for txn with settlement due date greater tha app date when CONFREDPRESDD is enabled
				--IF tLuxSpecific = 0 THEN
				--FCIS_14.5.0.0.0$HSBCHK_Sprint5.5:: GLOBALTA-9418:: Mohan Sarma :: 22-Mar-2022 ::  STARTS
				--Below condition has been added to allow redemption confirmation for txn with settlement due date greater tha app date only when CONFREDPRESDD is enabled
				--IF tLuxSpecific = 0 AND tConfRedPreSdd = 0 THEN
				IF tConfRedPreSdd = 0 THEN
				--FCIS_14.5.0.0.0$HSBCHK_Sprint5.5:: GLOBALTA-9418:: Mohan Sarma :: 22-Mar-2022 ::  ENDS
			--FCIS_14.5.0.0.0$HSBCHK_Sprint5.4:: GLOBALTA-8073:: Mohan Sarma :: 14-Mar-2022 ::  ENDS
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_38 :: Internal fix ::Malar ::25Nov2021 End
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_13 :: BSTA-7473 :: Bidisha :: 14-Dec-2020 :: Ends
            -- Praveen UAT/4947 - End
				--Binoy HSBC Temp
				If (blnSettleTxn And pkgAllocationStructures.pkgUHTxnRecord.TransactionType = '03' And tAutoSettleSwitch <> 'N' And tSettlementDueDate > ipAppDate) Then
            		dbg ('Auto settle switch blnSettleTxn is set to false ->tSettlementDueDate > ipAppDate');
            		pkgSettlementProcess_h_Custom.pkgSettleError := 'Settlement Due Date is greater than application date : ' || tSettlementDueDate;
					blnSettleTxn    := False;
				End If;
				--Binoy HSBC Temp
			-- Praveen UAT/4947 - Start
			END IF;
			-- Praveen UAT/4947 - End
            dbg ('tSpResultTblRec.ErrorCode    = '||tSpResultTblRec.ErrorCode);
            dbg ('tSpResultTblRec.Description  = '||tSpResultTblRec.Description);
			dbg ('pkgSettlementProcess_h_Custom.pkgSettleError : ' || pkgSettlementProcess_h_Custom.pkgSettleError);

            If Not blnSettleTxn Then
                dbg('Transaction Not Settled so continuing with the next transaction');
				--Vazeem@HSBC FCIS6.3/242 Start
				tErrorCode := 'E-NOTSETTLE';
				--QC12757 Pradeep Saklani 19-02-2014 Start
				--tErrorDescription := 'Settlement Checks Failed.';
				/*Start Sathiss On 23-Aug-2016 For HSBC FCIS_12.1.0.1 - IUT#251*/
				-- tErrorDescription := NVL(Pkgsettlementprocess.pkgSettleError,'Settlement Checks Failed.');
				tErrorDescription := NVL (pkgSettlementProcess_h_Custom.pkgSettleError,'Settlement Checks Failed.');
				/*End Sathiss On 23-Aug-2016 For HSBC FCIS_12.1.0.1 - IUT#251*/
				--QC12757 Pradeep Saklani 19-02-2014 End
				tErrorNumber := 20358;
				--Vazeem@HSBC FCIS6.3/242 End
                Raise ContinueNext;
            End If;
            --Raman Ends Changes on 05-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
            --FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Auto settlement of the switch in leg  : sai kumar/Dinesh :: 23-Jun-2011 :: Start
            -- Praveen HSBC UAT/3367 - Start
            -- Settle the Sub leg if confirm redemption thru screen
            If tAutoSettleSwitch <> 'N' And blnSettleTxn Then
            --If (tAutoSettleSwitch <> 'N' Or tOnline > 0) And blnSettleTxn Then
            -- Praveen HSBC UAT/3367 - End
					--Binoy HSBC Temp
				If pkgAllocationStructures.pkgUHTxnRecord.TransactionType = '03' and pkgAllocationStructures.pkgUHTxnRecord.RefType = 'PS' Then
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 Start
					SELECT 	Mod_No
					INTO	tMod_No
					FROM 	ClearingTbl
					WHERE 	TransactionNumber = tSubscriptionTxnNum;
					--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 End
					Begin
						SpAgyUpdClg(tSubscriptionTxnNum,
						ipAppDate,
						'CLG',
						'A',
						'Auto Cleared by System',
						3,
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 Start
						-- 0,
						tMod_No,
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR R1 :: #70 :: Javeed ::23-Aug-2016 End
						ipAppDate,
						ipModuleID,
						'SYSTEM',
						ipAppDate,
						ipKeyString,
						-- Praveen HSBC UAT/3367 - Start
						-- Dont commit Sub Until Red Completed
						--True,
						False,
						-- Praveen HSBC UAT/3367 - End
						--null, nagaraju b hsbc upgrade there is no input perameter for reversal
						opSettled,
						null,
						null,
						null
						,null --ipsiid   nagaraju b hsbc upgrade
						);


						dbg('After SpAgyUpdClg');

						Select ErrorCode,Description,ErrorNumber
						into  tErrorCode,tErrorDescription,tErrorNumber
						from spResultTbl
						Where KeyString = ipKeyString;
						 --Binoy hsbc temp
						 --IF  tErrorCode <> 'I-SUCCESS' Then
						 IF  tErrorCode <> 'I-SUCCESS' And Not opSettled Then
						 --Binoy hsbc temp
								dbg(tErrorCode || 'is the Error Code');
								dbg('switch in leg not settled');
								Raise ContinueNext;
						End if;

					Exception
						When Others Then
							IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
								COMMIT;
							END IF;
					End;
				End If;
			End If;
			--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Auto settlement of the switch in leg  : sai kumar/Dinesh :: 23-Jun-2011 :: End
            dbg('p3'||pkgAllocationStructures.pkgUHTxnRecord.TransactionDate);
            dbg('p3'||pkgAllocationStructures.pkgUHTxnRecord.Ageingacrossdistributor);
            dbg('p3'||pkgAllocationStructures.pkgUHTxnRecord.FundID);
            --Check for TPR flag
            pkgAllocationStructures.pkgAllowUnSettledTrades := False;
            dbg('p3.1');
            For EachTPR In c_GetTPRInfo
                (pkgAllocationStructures.pkgUHTxnRecord.FundID,
                pkgAllocationStructures.pkgUHTxnRecord.TransactionDate)
            Loop
                If EachTPR.LinkToUnSettledInflows <> 0 Then
                    pkgAllocationStructures.pkgAllowUnSettledTrades := True;
                End If;
            End Loop;
            dbg('p4');
            --If yes, then check for Linked Unsettled txns from ageing
            tSettled := 'Y';
            If pkgAllocationStructures.pkgAllowUnSettledTrades Then
                --FCIS 6.3 HSBC Development - Transaction Auto Completion on Clearing - by Jai Mohan on 18-May-2006 - Start
                --The following Check is commented since the check is happening in pkgAllocRedSwitchFns.sfFmgConfRedemption
                /*
                blnFound := False;
                For EachAgingRec In c_GetAgingDetails(pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber) Loop
                    blnFound := True;
                End Loop;

                --Redemption is linked to unsettled inflows, proceed with other transactions.
                If blnFound Then
                    dbg('p4 going out');
                    --Vazeem@HSBC Retro From AFS On 15-Feb-2006
		    --Sudhakar@AFS-UAT5.10/2 on 15-Mar-2005 Start End
		    tErrorCode := 'E-LINKTOUNSETTL';
		    tErrorDescription := 'Redemption is linked to unsettled inflows';
		    tErrorNumber := 90189;
		    --Sudhakar@AFS-UAT5.10/2 on 15-Mar-2005 End
		    --Vazeem@HSBC Retro From AFS On 15-Feb-2006 End
                    Raise ContinueNext;
                End If;
                 */
                --FCIS 6.3 HSBC Development - Transaction Auto Completion on Clearing - by Jai Mohan on 18-May-2006 - Ends
                dbg('p5');
                --If everything is settled, then check if its agedacross distributor
                --If yes, then check the clearinghoffstatus from TxnLinkTbl
                tSettled := 'Y';

				--Raja Start Retro For HSBC-SGP Migration on 26-aug-2008 >>
				--Vasuki@AFS-LIVE5.10/257(CR76) On 04/Oct/2005 Start
				--Moved this portion above
					/**
                If pkgclientctrystructures.pkafsspecific = 2 Then
                    spcmncheckclientctry('AFSSPECIFIC',pkgclientctrystructures.pkafsspecific,ipmoduleid);
                End If;

                If pkgallocationstructures.pkgdistributorinstallation = 2 Then
                    Select DistributorInstallation
                    Into pkgAllocationStructures.pkgDistributorInstallation
                    From DefaultsTbl
                    Where FpKey = ipModuleID;
                End If;
					**/
				--Vasuki@AFS-LIVE5.10/257(CR76) On 04/Oct/2005 End
				--Raja End Retro For HSBC-SGP Migration on 26-aug-2008 <<

                If pkgAllocationStructures.pkgAllowUnSettledTrades And
                   pkgClientCtryStructures.pkAfsSpecific <> 0 And
                   pkgAllocationStructures.pkgDistributorInstallation <> 0 Then
                    --The transaction confirmation needs to be done in AMC !!
                    blnFound := False;
                    For EachRec In c_IsTxnPaymentConfirmedAtAMC Loop
                        blnFound := True;
                        If Nvl(EachRec.ClearingHOffStatus,'U') <> 'P' Then
                            tSettled := 'N';
                        End If;
                    End Loop;

                    If Not blnFound Then
                        dbg('p5 going out');
                        --Raise ContinueNext;
                        dbg('Just GoAhead...it might CASHNOMINEE txn');
                    End If;

                End If;
            End If;
            dbg('p6');
--AFS Retro Hari@Blore 28/11/2005(Vasuki 5.4 UAT/251 Retro on 09/Apr/2004 Start)
			BEGIN
				dbg('Before conf select');
				SELECT ConfirmationLag INTO tConfLag FROM TxnProcessingRulesTbl
				WHERE FundID = EachRec.FundID
				AND Transactiontype = '03'
				--AND AuthType = 'A'  --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade
				AND RuleEffectiveDate = (SELECT MAX(RuleEffectiveDate)
								FROM FundDemographicsTbl
								WHERE Fundid = EachRec.FundID
								--Anil@AFS FCIS5.10 Retro on 28-Feb-2005 Start >>
								--AND RuleEffectiveDate <= tTxnDate
								AND  RuleEffectiveDate <= pkgAllocationStructures.pkgUHTxnRecord.TransactionDate
								--Anil@AFS FCIS5.10 Retro on 28-Feb-2005 End   <<
								--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016
								--AND AuthType = 'A'
								--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
								--AND Auth_Stat = 'A'
								AND ONCE_AUTH ='Y' AND RECORD_STAT ='O'
								--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
								--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  end on 25-Feb-2016
								AND FundEnabled != 0);
				dbg('confirmationlag: ' || tConfLag);
			EXCEPTION
				WHEN OTHERS THEN
					tErrorCode := 'E-SELECT';
					tErrorDescription := 'Txn processing rules details not found';
					tErrorNumber := 20043;
					Raise ContinueNext;
			END;

			dbg('ipAppDate: ' || ipAppDate);
			dbg('EachRec.DateAlloted  : ' || EachRec.DateAlloted );
			tConfDate := EachRec.DateAlloted + tConfLag;

			dbg('EachRec.ConfirmationDate : ' || EachRec.ConfirmationDate);

			--Raja Start Retro For HSBC-SGP Migration on 26-aug-2008 >>
			--Narmada @AFS-LIVE5.10/353 on 27-May-2006 Start
			--Sushree@HSBC FCIS6.5 UAT/1845 start
			IF pkgClientCtryStructures.pkAfsSpecific <> 0 THEN
			--Sushree@HSBC FCIS6.5 UAT/1845 end
			tCount	:= 0;
			Begin
				Select Count(*) Into tCount
				From HolidayTbl
				Where EntityType='S'And EntityId='SYSTEM'
				And Year =To_char(tConfDate,'YYYY');
			Exception
				When No_Data_Found Then
					tErrorNumber		:=	90220;
					tErrorCode 			:= 'E-NOCALMAINT';
					tErrorDescription	:= 'Calender  is not maintained for System for the Year '|| tConfDate;
					Raise 	ContinueNext;
				When Others Then
					tErrorNumber		:=	20058;
					tErrorCode 			:=  'E-SQLERR';
					tErrorDescription	:= 	Substr(SQLERRM,1,255);
					Raise 	ContinueNext;
			End;
			If tCount = 0 Then
				dbg('Calender is not maintained for System for the Year ');
				tErrorNumber		:=	90220;
				tErrorCode 			:= 'E-NOCALMAINT';
				tErrorDescription	:= 'Calender  is not maintained for System for the Year '|| To_char(to_date(tConfDate,'DD-MON-YY'),'YYYY');
				Raise 	ContinueNext;
			End if;
			--Narmada @AFS-LIVE5.10/353 on 27-May-2006 End
			--Raja End Retro For HSBC-SGP Migration on 26-aug-2008 <<
			--Sushree@HSBC FCIS6.5 UAT/1845 start
			END IF;
			--Sushree@HSBC FCIS6.5 UAT/1845 end
			
			-- Added By Tanmay HSBC_R6 (IUT1)ISSUE#NO:-112 #####START######
			-- Code Moved from Up to Inside the Loop.
			dbg('EachRec.TransactionCurrency								'||EachRec.TransactionNumber);
			dbg('pkgAllocationStructures.pkgUHTxnRecord.TransactionCurrency	'||pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber);
			dbg('pkgAllocationStructures.pkgUHTxnRecord.AMCID				'||pkgAllocationStructures.pkgAllocFndRulesRecord.AMCID);
			dbg('pkgAllocationStructures.pkgUHTxnRecord.FundId				'||pkgAllocationStructures.pkgUHTxnRecord.FundID);
			PkgCustomUtils_Custom.spCmnCheckClientCtryAMC('WITHHELDPAYMENT',
														   pkgAllocationStructures.pkgAllocFndRulesRecord.AMCID,
														   opRetValue
														 );
			dbg('opretvalue'||opRetValue);
			Dbg('tAmcId before client Country ' ||tAmcId);
			IF (opRetValue>0) THEN
				BEGIN
					SELECT  Nvl(C.KYCRECEIVED, 0)
					  INTO tKycReceived
					FROM CONSOLIDATEDTXNTBL C
					WHERE C.TRANSACTIONNUMBER=EachRec.TransactionNumber
						AND   C. RECORD_STAT='O'
						AND   c.ONCE_AUTH='Y'
						AND	  C.OLDTRANSACTIONNUMBER IS  NULL;-- DOUBT IF NULL WHAT TO DO ????(SAY OLD RECORD WHERE kyc IS NOT MAINTAINED.)
				EXCEPTION WHEN OTHERS THEN
					--FCIS_12.4.0.0.0$HSBCHK_R16 - Praveena :: Sonar Changes STARTS
					--NULL;
					   Dbg('Line @  	' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
					--FCIS_12.4.0.0.0$HSBCHK_R16 - Praveena :: Sonar Changes ENDS
				END ;
				dbg('tKycReceived------------->'||tKycReceived);
				IF tKycReceived=0 THEN
					 tErrorCode 		:= 'E-KYCNOTRECEIVED';
					 tErrorDescription 	:= 'Transaction KYC flag is No';
					 tErrorNumber 		:= 22090;
					Raise ContinueNext;
				END IF;
			END IF;
			-- Added By Tanmay HSBC_R6 (IUT1)ISSUE#NO:-112 #####END######
      ----FCIS_12.4.0.0.0$HSBCHK_R7 :: master account :: Manisha Jha :: 21-JUN-2018 :: STARTS-------------------------------------
          dbg('EachRec.TransactionNumbe		'||EachRec.TransactionNumber);
          SELECT COUNT(1)
           INTO T_COUNT
          FROM MAPROCESSTXNTBL_CUSTOM;
          IF (T_COUNT>0) THEN
            DBG('PARAMETER IS MAINTENED  IN PARAMSTBL');
            pkgMasterAccount_h_custom.spInitMActVariables(pkgglobal.moduleid, tErrorCode,tErrorDescription);
            IF tErrorCode <> 'I-SUCCESS' THEN
            DBG('FAILED WHILE FETCHING SCHEMA FLAG');
            RAISE ContinueNext;
            END IF;
            DBG('SCHEMA FLAG'||pkgMasterAccount_h_custom.PkgSchemaFlag);
            IF pkgMasterAccount_h_custom.PkgSchemaFlag='D' THEN
      				 dbg('we are in destination schema');    
               SELECT COUNT(1) INTO  TMaRecCount
               FROM MAPROCESSTXNTBL_CUSTOM
               WHERE DESTRANSACTIONNUMBER=EachRec.TransactionNumber
               AND EVENTCODE='TXNALC'
               AND STATUS='Y';
               dbg('TMaRecCount'||TMaRecCount);
                IF TMaRecCount>0 THEN
                  dbg('conf redmeption should not aalowed');
                  tErrorCode 		:= 'I-FAIL';
                  tErrorDescription 	:= 'CONFIRM REDEMPTION IS NOT ALLOWED FOR MASTER ACCOUNT REPLICATED TXN';
                  tErrorNumber 		:= 22090;
                   spReplicateInsertError_Custom(tErrorCode ,tErrorDescription ,EachRec.TransactionNumber,null,null);
                  Raise ContinueNext;
                END IF;	
            END IF;
          END IF;
        ----FCIS_12.4.0.0.0$HSBCHK_R7 :: master account :: Manisha Jha :: 21-JUN-2018 :: STARTS-------------------------------------
			

				--Prathish@AFS-UAT5.5/296 - 28-Jul-2004 - Start
			IF sfFmgIsHoliday(TO_CHAR(tConfDate,'DD-MON-YYYY')) THEN
				SELECT ModuleID INTO tModuleID FROM DefaultsTbl A, ModuleProfileSyn b
				WHERE a.FPKey = b.ModuleID
				AND ModuleType = 'FMG' AND ROWNUM < 2;
				spFmgGetNextWorkDate(tConfDate
									, 1
									, tConfDate
									, tErrorCode
									, tErrorDescription
									, tModuleID
									--Raja Start Retro For HSBC-SGP Migration on 26-aug-2008 >>
									--Narmada @AFS-LIVE5.10/372 on 27-Apr-2006 Start
									,EachRec.TransactionCurrency
									,'Y'
									--Narmada @AFS-LIVE5.10/372 on 27-Apr-2006 End
									--Raja End Retro For HSBC-SGP Migration on 26-aug-2008 <<
									);

				--Raja Start Retro For HSBC-SGP Migration on 26-aug-2008 >>
				--Narmada@AFS-LIVE5.10/353	on 30-Apr-2006	Start
				If tErrorCode <> 'I-SUCCESS' Then
					Raise 	ContinueNext;
				End if;
				--Narmada@AFS-LIVE5.10/353	on 30-Apr-2006	Start
				--Raja End Retro For HSBC-SGP Migration on 26-aug-2008 <<
			END IF;
			--Prathish@AFS-UAT5.5/296 - 28-Jul-2004 - End
			dbg('tConfDate: ' || tConfDate);
      --FCIS_14.5.0.0.0$HSBCMINT :: Sprint5.6 :: GLOBALTA-11406:: Tanu Shree:: 08-Apr-2022 :: Starts
      if tConfRedPreSdd = 0 then
      --FCIS_14.5.0.0.0$HSBCMINT :: Sprint5.6 :: GLOBALTA-11406:: Tanu Shree:: 08-Apr-2022 :: Ends
      --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
      If EachRec.ConfirmationDate >= tSettlementDueDate Then
        --Existing logic
        --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
			if EachRec.ConfirmationDate > tConfDate Then
				dbg('tConfDate: ' || tConfDate);
				--Anil@AFS-UAT5.10/37 on 04-Apr-2005 Start >>
				--For Unsettled Redemptions Transactions, if the confirmation date
				--goes beyond the Confirmation allowed limit,Confirmation date will
				--be reset back to maxmimum allowed limit.
				
				If pkgAllocationStructures.pkgAllowUnSettledTrades Then
					EachRec.ConfirmationDate:=tConfDate;
				Else
				--Anil@AFS-UAT5.10/37 on 04-Apr-2005 End   <<
					tErrorCode := 'E-CONFDATE';
					tErrorDescription := 'Confirmation Date is greater then allowed limit';
					tErrorNumber := 24593;
					Raise ContinueNext;
				--Anil@AFS-UAT5.10/37 on 04-Apr-2005 Start >>
				End if;
					--Anil@AFS-UAT5.10/37 on 04-Apr-2005 End   <<
			End If;
        --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
        --Bypass Existing logic
      End If;
      --FCIS_14.5.0.0.0$HSBCMINT :: Sprint5.6 :: GLOBALTA-11406:: Tanu Shree:: 08-Apr-2022 :: Starts
      END IF;
      --FCIS_14.5.0.0.0$HSBCMINT :: Sprint5.6 :: GLOBALTA-11406:: Tanu Shree:: 08-Apr-2022 :: End
      --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
			--Raja Start Retro For HSBC-SGP Migration on 26-aug-2008 >>
			--Narmada @AFS-LIVE5.10/372 on 27-Apr-2006 Start
			--if sfFmgIsHoliday(to_char(EachRec.ConfirmationDate,'dd-mon-yyyy')) then
			--Kiran@HSBC FCIS6.5 On 24-MAR-2011 PROD/2977 start
			If tREDCONFCCYCHECK=2 Then
				spCmnCheckClientCtry('REDCONFCCYCHECK', tREDCONFCCYCHECK,ipmoduleid);
			End If;

			If tREDCONFCCYCHECK <> 0 Then
				tCCYCHECK:='Y';
				tEntityId:=EachRec.TransactionCurrency;
			Else
				tCCYCHECK:='F';
				tEntityId:=EachRec.FundID;
			End If;
			--IF sfFmgIsHoliday(TO_CHAR(EachRec.ConfirmationDate,'DD-MON-YYYY'),EachRec.TransactionCurrency,'Y') THEN
      --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish START
      /*IF sfFmgIsHoliday(TO_CHAR(EachRec.ConfirmationDate, 'DD-MON-YYYY'),
      tEntityId,
      tCCYCHECK)  THEN*/
	  --Pradeep Saklani : CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches : IUT Fix : 17-April-2015 Start
	  spCmnCheckClientCtry('REDCONFPAIDDT', tREDCONFPAIDDT, ipmoduleid);
	  dbg('EachRec.PaidDate' || EachRec.PaidDate);
      dbg('tREDCONFPAIDDT' || tREDCONFPAIDDT);
	  If sfFmgIsHoliday(TO_CHAR(EachRec.ConfirmationDate,'DD-MON-YYYY'),tEntityId,tCCYCHECK) AND tREDCONFPAIDDT = 0 THEN
	  --Pradeep Saklani : CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches : IUT Fix : 17-April-2015 End
        --CRF2925 :: GTAP Automatic Settlement for Redemptions and Switches :: March 2015 :: Harish END
			--Kiran@HSBC FCIS6.5 On 24-MAR-2011 PROD/2977 End
			--Narmada @AFS-LIVE5.10/372 on 27-Apr-2006 End
			--Raja End Retro For HSBC-SGP Migration on 26-aug-2008 <<
				dbg('Error in holiday check , rolling back:');
				tErrorCode := 'E-HOLDAT';
				tErrorDescription := 'The date entered is a Holiday';
				tErrorNumber := 23716;
				Raise ContinueNext;
			Else
				/*IF NOT pkgAllocRedSwitchFns.sfFmgConfRedemption(ipMakerID, ipAppDate) THEN
				tErrorCtr := tErrorCtr + 1;
				ROLLBACK;*/
				dbg('not a holiday ');
				--Anil@AFS FCIS5.10 Retro on 28-Feb-2005 Start >>
				--Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - Start
				dbg('p6');
            If tSettled = 'Y' Then
            --Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - End
		                --IF NOT pkgAllocRedSwitchFns.sfFmgConfRedemption(ipMakerID, ipAppDate,ipModuleid) THEN
		                --Vazeem@HSBC FCIS6.3/242 Start
		                pkgAllocationStructures.pkgErrorCode := NULL;
		                --Vazeem@HSBC FCIS6.3/242 End
		                IF NOT pkgAllocRedSwitchFns.sfFmgConfRedemption(ipMakerID, EachRec.ConfirmationDate,ipModuleid) THEN
							dbg('Error in sfFmgConfRedemption, rolling back:');
							tErrorCode := pkgAllocationStructures.pkgErrorCode;
							tErrorDescription := pkgAllocationStructures.pkgErrorMsg;
							tErrorNumber := pkgAllocationStructures.pkgErrorNumber;
							--Sankha@GSUPP FCIS 6.5 PROD/4294 Changes on 23-May-2013 START
							--Overwriting false success code and NULL
							IF NVL(tErrorCode, 'I-SUCCESS') = 'I-SUCCESS' THEN
								tErrorCode := 'E-FAILCONF';
								tErrorDescription := 'Redemption Confirmation Failed';
								tErrorNumber := 21002;
							END IF;
							--Sankha@GSUPP FCIS 6.5 PROD/4294 Changes on 23-May-2013 END
							Raise ContinueNext;
							--Vazeem@HSBC FCIS6.3/242 Start
		                    --tErrorCtr := tErrorCtr + 1;
							--FCIS 6.3 HSBC Development - COMMIT/ROLLBACK operation based on commitflag- by Jai Mohan on 22-May-2006
							--IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
							--	ROLLBACK;
							--END IF;
						ELSE
							If pkgAllocationStructures.pkgErrorCode Is NOT NULL
								AND pkgAllocationStructures.pkgErrorCode <> 'I-SUCCESS' Then
								dbg('Error in sfFmgConfRedemption:'||pkgAllocationStructures.pkgErrorCode);
								tErrorCode := pkgAllocationStructures.pkgErrorCode;
								tErrorDescription := pkgAllocationStructures.pkgErrorMsg;
								tErrorNumber := pkgAllocationStructures.pkgErrorNumber;
								Raise ContinueNext;
							End If;
							--Vazeem@HSBC FCIS6.3/242 End
							--Salonee @HSBC FCIS6.5 CRF2443 Transaction Activity Log Report 11-Oct-2011 Start
							dbg ('Inside spFmgConfirmRedemption: Transaction Activity Log');
							tCalledFromStatus	:= 'ALLOCATION';
							dbg ('Sal: spFmgConfirmRedemption: tCalledFromStatus: ' || tCalledFromStatus || ' and EachRec.TransactionNumber: ' || EachRec.TransactionNumber);
							----no spInsertTxnStatus procedure in 12.1
							--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25-Feb-2016 
							/*
							spInsertTxnStatus(
												EachRec.TransactionNumber,
												ipMakerID,
												ipModuleid,
												tCalledFromStatus,
												tErrorCode,
												tErrorNumber,
												tErrorDescription
											);
							*/
							spInsertTxnStatus_Custom(
												EachRec.TransactionNumber,
												ipMakerID,
												ipModuleid,
												tCalledFromStatus,
												tErrorCode,
												tErrorNumber,
												tErrorDescription
									);

							--nagaraju b hsbc End on 25-Feb-2016
							dbg ('Sal: spFmgConfirmRedemption: tErrorCode: ' || tErrorCode || ' and tErrorNumber: ' || tErrorNumber || ' and tErrorDescription: ' || tErrorDescription);
							--Salonee @HSBC FCIS6.5 CRF2443 Transaction Activity Log Report 11-Oct-2011 End
                END IF;
                dbg('p7');
                --fcis 5.5. prasanna/harsh afs/65 changes start
                --FCIS 6.3 HSBC Development - Transaction Auto Completion on Clearing - by Jai Mohan on 18-May-2006 - Start
                --The following lines are commented since the Updation of Settled column of
                --UHBalLedgerTbl is moved to pkgAllocRedSwitchFns.sfFmgConfRedemption
                /*
                if nvl(pkgAllocationStructures.pkgUHTxnRecord.PaymentStatus,'A') = 'A' then
                    --start prasanna 04-feb-2004. fcis5.5 AFS/84 changes 9NT202
                    UPDATE UHBalLedgerTbl
                    SET Settled = 'Y'
                    WHERE TransactionNumber = pkgAllocationStructures.pkgUHTxnRecord.TransactionNumber
                        AND UnitholderID = pkgAllocationStructures.pkgUHTxnRecord.UnitHolderID
                        AND FundID = pkgAllocationStructures.pkgUHTxnRecord.FundID;
                    --end prasanna 04-feb-2004. fcis5.5 AFS/84 changes 9NT202
                end if;
                */
                --FCIS 6.3 HSBC Development - Transaction Auto Completion on Clearing - by Jai Mohan on 18-May-2006 - End
					--Sudhakar@HSBC FCIS6.3 UAT/267 on 16-Oct-2006 Start
					--Uncommented since it is required for generating IMS and IFAS Interfaces
					--Sudhakar@AFS-UAT5.10/2 on 15-Mar-2005 Start
					--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  start on 25_may_2016
					--below insertion into RedemptionConfirmationTbl is handled in pkgAllocRedSwitchFns.sfFmgConfRedemption_Custom post hook
					/*INSERT INTO RedemptionConfirmationTbl
					(
						TransactionNumber,
						ConfirmationDate,
						Remarks,
						MAKERID,
						MAKERDATE,
						CHECKERID,
						CHECKERDATE,
						TIMESTAMP
					)
					VALUES
					(
						EachRec.TransactionNumber,
						EachRec.ConfirmationDate,
						null,
						ipMakerID,
						ipAppDate,
						NULL,
						NULL,
						SysDate
					);
					*/
					--Sudhakar@AFS-UAT5.10/2 on 15-Mar-2005 End
					--Sudhakar@HSBC FCIS6.3 UAT/267 on 16-Oct-2006 End

					--Raja Start Retro For HSBC-SGP Migration on 26-aug-2008 >>
					--Vasuki@AFS-LIVE5.10/257(CR76) On 04/Oct/2005 Start
					If ipUpdHandOffStatus <> 0 And pkgAllocationStructures.pkgDistributorInstallation <> 0 Then
						Update Fcis_TransactionLinkTbl	Set ClearingHOffStatus = 'A'
						Where SourceTxnNumber = EachRec.TransactionNumber;
					End If;
					--Vasuki@AFS-LIVE5.10/257(CR76) On 04/Oct/2005 Start
					--Raja End Retro For HSBC-SGP Migration on 26-aug-2008 <<

                --fcis 5.5. prasanna/harsh afs/65 changes end
            --Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - Start
            End If;
            --Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - End
            dbg('p8');
            --FCIS 6.3 HSBC Development - COMMIT/ROLLBACK operation based on commitflag- by Jai Mohan on 22-May-2006
            IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
                COMMIT;
            END IF;
			End If;

        --Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - Start
        Exception
            When ContinueNext Then
			    IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
					RollBack to spConfRed;
				END IF;
				tErrorCtr := tErrorCtr + 1;
				--Sankha@GSUPP FCIS 6.5 PROD/4294 Changes on 23-May-2013 START
				--Overwriting false success message as it has come to error part
				IF NVL(tErrorCode, 'I-SUCCESS') = 'I-SUCCESS' THEN
					tErrorCode := 'E-FAILCONF';
					tErrorDescription := 'Redemption Confirmation Failed';
					tErrorNumber := 21003;
				END IF;
				--Sankha@GSUPP FCIS 6.5 PROD/4294 Changes on 23-May-2013 END
				UPDATE ConfRedemptionProcessTbl
				SET errorcode = tErrorCode
				/*Start Sathiss On 23-Aug-2016 For HSBC FCIS_12.1.0.1 - IUT#251
				-- 1. error code is hard coded to E-NOTSETTLE always
				-- 2. so sfgeterrormessage will not be able to get the actual error message for the actual error code is been identified in pkgSettlementProcess_h_Custom
				-- 3. so the screen always displays Settlement Checks Failed. as error message
				*/
				--, errordescription = sfgeterrormessage(tErrorCode, tErrorDescription, null, ipMakerID)
				,ErrorDescription = tErrorDescription
				/*End Sathiss On 23-Aug-2016 For HSBC FCIS_12.1.0.1 - IUT#251*/
				, errornumber = tErrorNumber
				where transactionnumber = EachRec.TransactionNumber
				and keystring = ipKeystring;
			    IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
					COMMIT;
				END IF;
	     	WHEN OTHERS THEN
			    IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
	                RollBack to spConfRed;
				END IF;
				tErrorCtr := tErrorCtr + 1;
				tErrorDescription := substr(SQLERRM,1,255);
				UPDATE ConfRedemptionProcessTbl
				SET errorcode = 'E-SQLERR'
				, errordescription = 'Please contact FLEXCUBE support'
				--, errordescription = tErrorDescription
				, errornumber = 20058
				where transactionnumber = EachRec.TransactionNumber
				and keystring = ipKeystring;
			    IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
					COMMIT;
				END IF;
        End;
        --Prakash@FCIS5.10 - 9NT268 - UnSettled Trades - 20/12/2004 - End
        dbg('p9');
    End Loop;
    dbg('After c_ConfRed Cursor Loop');
    dbg('t errorcount------------------>'||tErrorCtr);
	--Vazeem@HSBC FCIS6.3/242 Start
    --Delete FROM ConfRedemptionProcessTbl where KeyString = ipKeyString;
    --Vazeem@HSBC FCIS6.3/242 End
    --------------------------------------------------------------------

	--FCIS_12.4.0.0.0$HSBCHK_R7 :: master account :: Manisha Jha :: 21-JUN-2018 :: STARTS-------------------------------------
    dbg('testing confirmredemption----------------------------------------------------------------------');
    dbg('transactionnumber is	'||iptransactionnumber);
    DBG('IPKEYSTRING is			'||ipKeyString);
   Select Count(1) INTO T_SchemaCOUNT
   from Fcisschemalinktbl
   Where moduleid IN (Select paramText
                      from paramsTbl
                      where Paramcode='MACTSETUP'
                      and UPPER(paramValue) IN ('DESTINATION','SOURCE'))
   and instanceid = (Select instanceid from Fcisschemalinktbl
                       where moduleid = PkgGlobal.ModuleId);
	 DBG('PARAMETER IS MAINTENED  IN PARAMSTBL');
   IF T_SchemaCOUNT>0 THEN
      IF pkgMasterAccount_h_custom.PkgSchemaFlag IS NULL THEN
        pkgMasterAccount_h_custom.spInitMActVariables(pkgglobal.moduleid,opErrorCode,opErrorDesc);
        IF opErrorCode <> 'I-SUCCESS' THEN
          DBG('FAILED WHILE FETCHING SCHEMA FLAG');
          dbg('error is'||sqlerrm);
         END IF;
       END IF;
        DBG('SCHEMA FLAG'||pkgMasterAccount_h_custom.PkgSchemaFlag);
        IF pkgMasterAccount_h_custom.PkgSchemaFlag = 'S' THEN
          BEGIN
            SELECT 	C.TRANSACTIONNUMBER,
                C.UNITHOLDERID,
                C.FUNDID,
                U.externalreferenceid BULK COLLECT
                INTO p_ConfRedRec
            FROM ConfRedemptionProcessTbl C, unitholdertbl_custom U
            WHERE C.UNITHOLDERID = U.UNITHOLDERID
              AND U.accountprofiletype = 'T2'
              AND C.ErrorCode is Null
              AND c.KeyString = ipKeyString
              AND EXISTS (SELECT 1
                    FROM FUNDPREFERENCEHDRTBL_CUSTOM F
                    WHERE F.fundid = c.fundid
                    AND F.MASTERACCOUNTAPPLICABLE = 'Y');
            EXCEPTION
              WHEN NO_DATA_FOUND THEN
                DBG('NO DATA FOUND SOMETHING WRONG WITH SQL QUERY');
                dbg('error is'||sqlerrm);
            WHEN OTHERS THEN
                DBG('error in SQL QUERY of MAPROCESSTXNTBL_CUSTOM -->');
                dbg('error is'||sqlerrm);
            END;
            DBG('COUNT OF CONFRM REDEMPTION REORD----------------->'||p_ConfRedRec.COUNT);
            tSchemaName:=pkgMasterAccount_h_custom.PkgDstSchema;
            dbg('schema name'||tSchemaName);
            IF p_ConfRedRec.COUNT>0 THEN
                FOR I IN p_ConfRedRec.First..p_ConfRedRec.Last LOOP
		            BEGIN
                        dbg('begin');
                        sql_stmt :='';
                        dbg('insert begin');
                        sql_stmt :=
                        'INSERT INTO '||tSchemaName||'.MAPROCESSTXNTBL_CUSTOM
                        VALUES
                          (	:a1,
                            :a2,
                            :a3,
                            :a4,
                            :a5,
                            :a6,
                            :a7,
                            :a8,
                            :a9,
                            :a10,
                            :a11,
                            :a12,
                            :a13,
                            :a14
                          )';
                        DBG('Sql query is -->'||sql_stmt);
                        Execute Immediate sql_stmt using  	'TXNCFM',
															p_ConfRedRec(i).p_UNITHOLDERID,
															p_ConfRedRec(i).p_externalreferenceid,
															'',
															p_ConfRedRec(i).p_FUNDID,
															p_ConfRedRec(i).p_TRANSACTIONNUMBER,
															'',-- P_MaProcessRec(K).SRCREFERENCENUMBER,
															'',-- P_MaProcessRec(K).DESTRANSACTIONNUMBER,
															'',-- P_MaProcessRec(K).DESREFERENCENUMBER,
															1,
															'N',
															sysdate,
															systimestamp,
															'' ;
                    EXCEPTION
						WHEN NO_DATA_FOUND THEN
							DBG('NO RECOED FOUND WHILE INERT');
							Dbg('backtrace: ' ||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
							dbg('error is'||sqlerrm);
						WHEN OTHERS THEN
							DBG('MASTER RECORD IS IN EXCEPTION IN INSERT');
							dbg('error is'||sqlerrm);
                    END;
                END LOOP;
            END IF;
        ELSE
          DBG('SAME SCHEMA----TAIWAN NOT ALLOWED TO DO THE PAYMENT CLEARING OF REPLICATED TXN');
          spInsertResultTbl('I-FAIL','','PAYMENT CLEARING NOT ALLOWED FOR MASTER ACCOUNT REPLICATED TXN', 'pkgSettlementProcess_h_Custom', 'SP-001',20056);
          spReplicateInsertError_Custom('I-FAIL' ,'PAYMENT CLEARING NOT ALLOWED FOR MASTER ACCOUNT REPLICATED TXN' , iptransactionnumber,null,null);
        END IF;
     END IF;
	--FCIS_12.4.0.0.0$HSBCHK_R7 :: master account :: Manisha Jha :: 21-JUN-2018 :: ENDS-------------------------------------
    Delete FROM AsyncProcessTbl WHERE Activity = 'CONFREDEMPTION';

    IF tErrorCtr = 0 THEN

		DELETE FROM ConfRedemptionProcessTbl where KeyString = ipKeyString;	--Prathish/Girish@AFS 5.4 UAT/251 - 30-Dec-2003
		DELETE FROM ConfRedProcessTbl_Custom where KeyString = ipKeyString;	--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade 
        spInsertResultTbl('I-SUCCESS','','Process ALL -RT Successful', 'spFmgConfRedemption_h_Custom', ipKeyString,20056);
    Else
		--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  Start on 25-Feb-2016
		DELETE FROM ConfRedProcessTbl_Custom WHERE KeyString = ipKeyString
		AND TRANSACTIONNUMBER IN (SELECT TRANSACTIONNUMBER
								FROM ConfRedemptionProcessTbl
								WHERE  KeyString = ipKeyString
								AND ErrorCode IS NULL);
		--Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade  End on 25-Feb-2016
        --Pushparaj @ AFS RETRO/104 on 17-Dec-2006 Starts
	DELETE FROM ConfRedemptionProcessTbl where KeyString = ipKeyString AND ErrorCode IS NULL; --Prathish/Girish@AFS 5.4 UAT/251 - 30-Dec-2003  --Delete statement missing for _custom
        --Anil@AFS-LIVE5.10/104 on 09-Jun-2005 Start >>
        --spInsertResultTbl('I-SUCCESS','','Process Failed for ' || tErrorCtr || ' records', 'spFmgConfirmRedemption', ipKeyString,20056);
        spInsertResultTbl('I-FAIL','','Process Failed for ' || tErrorCtr || ' records', 'spFmgConfirmRedemption', ipKeyString,20056);
        --Anil@AFS-LIVE5.10/104 on 09-Jun-2005 Start >>
        --Pushparaj @ AFS RETRO/104 on 17-Dec-2006 Ends
    End IF;

    --FCIS 6.3 HSBC Development - COMMIT/ROLLBACK operation based on commitflag- by Jai Mohan on 22-May-2006
    IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
        COMMIT;
    END IF;

RETURN;

EXCEPTION
    WHEN OTHERS then
         --FCIS 6.3 HSBC Development - COMMIT/ROLLBACK operation based on commitflag- by Jai Mohan on 22-May-2006
        IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
            ROLLBACK;
        END IF;

        Delete FROM ConfRedemptionProcessTbl where KeyString = ipKeyString;
		Delete FROM ConfRedProcessTbl_Custom where KeyString = ipKeyString; --Nagaraju B@FCIS_12.1.0.0.0$HSBCHK_R1 :: HSBC Upgrade 
        Delete FROM AsyncProcessTbl WHERE Activity = 'CONFREDEMPTION';
        spInsertResultTbl('E-SELECT','', '', 'spFmgConfirmRedemption',ipKeyString,20043);
        --FCIS 6.3 HSBC Development - COMMIT/ROLLBACK operation based on commitflag- by Jai Mohan on 22-May-2006
        IF Nvl(ipCommitFlag,'Y') = 'Y'  THEN
            COMMIT;
        END IF;

        RETURN;
END spFmgConfRedemption_h_Custom;
/