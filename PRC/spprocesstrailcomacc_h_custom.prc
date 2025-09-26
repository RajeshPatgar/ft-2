CREATE OR REPLACE PROCEDURE spProcessTrailcomAcc_h_custom(
ipKeyString         spResultTbl.KeyString%type,
ipKeyStringLog      spResultTbl.KeyString%type,
ipModuleID          Varchar2                  ,
ipAppDate           Date
)
IS
/***************************************************************************************************
STORED PROCEDURE            :spProcessTrailcomAcc_h_custom
PURPOSE                     :To Process Trailer Commission Accrual in parallell.
                             This Procedure picks up the valid Periodic Load setups from
                             PERIODICLOADLOGTBL_CUSTOM which is populated from pkgPeriodicLoadRouter_h_custom
                             and does the accrual of TC and updates the pkgPeriodicLoadRouter_h_custom.
ARGUMENTS                   :None
RETURN VALUE                :None
STORED PROCEDURES/FUNCTIONS CALLED  :pkgCalcTrailComm_h_Custom
TABLES ACCESSED             :PERIODICLOADLOGTBL_CUSTOM,PERIODICLOADACCTBL_CUSTOM and PeriodicLoadTbl_CUSTOM
AUTHOR                      :Vasuki A.N.
DATE CREATED                :12/May/2006 (As Part of FCIS6.3  9NT418 Release for HSBC)
**  Last Modified By        :Sandip jain
**  Last Modified On        :11/08/2006
**  Last Modified Reason    :FCIS 6.4 OASIS
****************************************************************************************************/

/***************************************************************************************************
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
**  Copyright © 1995 - 2007 by
**  Oracle Financial Services Software Limited.
**
**  Last Modified By        : T Prakash Kumar
**  Last Modified On        : 07/02/2007
**  Last Modified Reason    : FCIS6.5 - HSBC/6.5/ITR1/SCF#144
****************************************************************************************************/
pkgModuleID             UnitholderTbl.ModuleID%TYPE     ;
pkKeyString             spResultTbl.KeyString%type      ;
pkAppDate               Sysparamtbl.Datetoday%Type      ;
tErrorCode              spResultTbl.ErrorCode%type      ;
tErrorDesc              spResultTbl.Description%type    ;
tErrorProc              spResultTbl.ProcedureName%type  ;
tErrorNumber            spResultTbl.ErrorNumber%type    ;

tTxnCode                CONSTANT    VARCHAR2(2) := 'TA' ;
tTxnType                CONSTANT    VARCHAR2(1) := 'T'  ;
tAccrualNumber          PERIODICLOADACCTBL_CUSTOM.AccrualNumber%Type;
tErrorCounter           Number                          ;
tSuccessFlag            BINARY_INTEGER                  ;
tDiff                   BINARY_INTEGER := 1             ;
v_TillDate              PeriodicLoadTbl_CUSTOM.NextAccrualDate%Type;
tLastAccrualDate        PeriodicLoadTbl_CUSTOM.LastAccrualDate%Type;
tLastAccrualAppDate     PeriodicLoadTbl_CUSTOM.LastAccrualAppDate%Type;
tNextAccrualDate        PeriodicLoadTbl_CUSTOM.NextAccrualDate%Type;
--Jaison CR#2792 - Start
tNextAccrualDate_tmp	PeriodicLoadTbl_CUSTOM.NextAccrualDate%Type;
tMonthlyTcAcc		ClientCtryTbl.FunctionApplicable%type;
--Jaison CR#2792 - End

tEachRecord             PERIODICLOADLOGTBL_CUSTOM%RowType      ;

--Vasuki On 10/Apr/2006 For FCIS6.3  9NT418 Release Start
vOldFundId FundDemographicsTbl.FundId%Type              ;
VallocLag TxnProcessingrulesTbl.AllocationLag%Type      ;
--Vasuki On 10/Apr/2006 For FCIS6.3  9NT418 Release End
AccrualProcessInError   EXCEPTION                       ;
UnsuccessfulRun         EXCEPTION                       ;
--Pooja Sharma@HSBC PROD HSSIS-16860 Changes 08-Sep-2020 Starts
tLastAccDate			PERIODICLOADTBL_CUSTOM.LASTACCRUALDATE%TYPE;
tLastAccAppDate			PERIODICLOADTBL_CUSTOM.LASTACCRUALAPPDATE%TYPE;
tNextAccDate			PERIODICLOADTBL_CUSTOM.NEXTACCRUALDATE%TYPE;
tCount					PLS_INTEGER;
--Pooja Sharma@HSBC PROD HSSIS-16860 Changes 08-Sep-2020 Ends
PROCEDURE Dbg(p_msg VARCHAR2)  IS
l_Msg     VARCHAR2(32767);
BEGIN
l_Msg := 'spProcessTrailcomAcc_h_custom ==>'||p_Msg;
Debug.Pr_Debug('UT' ,l_Msg);
END Dbg;

--start prasanna 31-jan-2004.fcis5.5 9nt202 changes
procedure spinsertaccerrorlog(p_keystring                            periodicloadacerrlogtbl_Custom.keystring%type
                                ,p_accrualnumber                     periodicloadacerrlogtbl_Custom.accrualnumber%type
                                ,p_accrualdate                       periodicloadacerrlogtbl_Custom.accrualdate%type
                                ,p_referralentitytype                periodicloadacerrlogtbl_Custom.referralentitytype%type
                                ,p_entityid                          periodicloadacerrlogtbl_Custom.entityid%type
                                ,p_fromentitytype                    periodicloadacerrlogtbl_Custom.fromentitytype%type
                                ,p_toentitytype                      periodicloadacerrlogtbl_Custom.toentitytype%type
                                ,p_ruleeffectivefromdate             periodicloadacerrlogtbl_Custom.ruleeffectivefromdate%type
                                ,p_productid                         periodicloadacerrlogtbl_Custom.productid%type
                                ,p_groupid                           periodicloadacerrlogtbl_Custom.groupid%type
                                ,p_errorcode                         periodicloadacerrlogtbl_Custom.errorcode%type
                                ,p_description                       periodicloadacerrlogtbl_Custom.description%type
                                ,p_errornumber                       periodicloadacerrlogtbl_Custom.errornumber%type
                                ,p_subroutine                        periodicloadacerrlogtbl_Custom.subroutine%type
                                )
as
begin

        insert into periodicloadacerrlogtbl_Custom(keystring
                                                ,accrualnumber
                                                ,accrualdate
                                                ,referralentitytype
                                                ,entityid
                                                ,fromentitytype
                                                ,toentitytype
                                                ,ruleeffectivefromdate
                                                ,productid
                                                ,groupid
                                                ,errorcode
                                                ,description
                                                ,errornumber
                                                ,subroutine
                                                ,timestamp
                                                )
        values(p_keystring
            ,p_accrualnumber
            ,p_accrualdate
            ,p_referralentitytype
            ,p_entityid
            ,p_fromentitytype
            ,p_toentitytype
            ,p_ruleeffectivefromdate
            ,p_productid
            ,p_groupid
            ,p_errorcode
            ,p_description
            ,p_errornumber
            ,p_subroutine
            ,sfGetLocalTime(pkgModuleID)
            );

exception
	When No_Data_Found Then
		Dbg('No data found');
    when others then
        Dbg('Inside when others. Handled');
end spinsertaccerrorlog;
--end prasanna 31-jan-2004.fcis5.5 9nt202 changes

FUNCTION sfGetNextDate
(
ipOldDate           IN  Date,
ipProcessingFreq        IN  PeriodicLoadTbl_CUSTOM.ProcessingFreq%type
)
RETURN Date
IS

tNextDate   Date;

BEGIN
    Dbg('Inside GetNextDate');
    IF ipProcessingFreq = 'D' THEN
        tNextDate := ipOldDate + 1;
    ELSIF ipProcessingFreq = 'W' THEN
        tNextDate := ipOldDate + 7;
    ELSIF ipProcessingFreq = 'F' THEN
        tNextDate := ipOldDate + 14;
    ELSIF ipProcessingFreq = 'M' THEN
        tNextDate := ADD_MONTHS (ipOldDate, 1);
    ELSIF   ipProcessingFreq = 'Q' THEN
        tNextDate := ADD_MONTHS (ipOldDate, 3);
    ELSIF ipProcessingFreq = 'H' THEN
        tNextDate := ADD_MONTHS (ipOldDate, 6);
    ELSE
        tNextDate := ADD_MONTHS (ipOldDate, 12);
    END IF;

    --Dbg('NextDate = '||TO_CHAR (tNextDate, 'DD/MM/YYYY'));
    RETURN tNextDate;

END sfGetNextDate;

BEGIN

    Dbg ('--------------Inside spProcessTrailcomAcc_h_custom---------------');

    --Girish, FCIS6.2 HSBC Timezone changes, on 18/Jan/2006 introduced pkgModuleID variable.
    pkgModuleID     :=  ipModuleID;
    pkAppDate       :=  ipAppDate;
    --- Generate the Accrual Number ---
    tErrorProc  :=  'spProcessTrailcomAcc_h_custom';
    spCmnGenTxnNum(tTxnCode, tErrorCode, tErrorDesc, tAccrualNumber, tTxnType);

    Dbg ('---------- tAccrualNumber Generated ----------'||tAccrualNumber);

    --Vasuki@AFS - UAT5.5/131 on 29/May/2004 Start, Girish, FCIS5.7, retro done on 25/Jun/2004.
    --Jayalakshmi Start 24-Jan-2006 FCIS6.2 HSBC Changes for removing dependency on AFSSPECIFIC clientcountry parameter.
    --IF pkgclientctrystructures.pkafsspecific = 2 THEN
    IF pkgclientctrystructures.pkHierarchyTrailComm = 2 THEN
        --spCmnCheckClientCtry('AFSSPECIFIC', pkgclientctrystructures.pkafsspecific, ipModuleID);
        spCmnCheckClientCtry('HIERARCHYTRAILC', pkgclientctrystructures.pkHierarchyTrailComm, ipModuleID);
    --Jayalakshmi End 24-Jan-2006 FCIS6.2 HSBC Changes for removing dependency on AFSSPECIFIC clientcountry parameter.
    END IF;
    --Vasuki@AFS - UAT5.5/131 on 29/May/2004 End, Girish, FCIS5.7, retro done on 25/Jun/2004.

    --Jaison CR#2792 - Start
    spCmnCheckClientCtry('MONTHLYTCACC',tMonthlyTcAcc,ipModuleID);
    --Jaison CR#2792 - End
    If tErrorCode <> 'I-SUCCESS' Then
        spInsertResultTbl('E-SQLERR'
                            ,NULL
                            ,SUBSTR (sqlerrm, 1, 255)
                            ,'spCmnGenTxnNum'
                            ,ipKeyString
                            ,20013);
        Raise UnsuccessfulRun;
    End If;

    pkKeyString := ipKeyString;
    tErrorCounter := 0;

    --Vasuki On 10/Apr/2006 For FCIS6.3  9NT418 Release Start
    vOldFundId := '*';
    --Vasuki On 10/Apr/2006 For FCIS6.3  9NT418 Release End

    --spInitialize(ipAppDate);

    Dbg ('---------- pkKeyString : ----------'||pkKeyString);

    --FOR EachRecord IN PeriodicLoadAccrualCur

    LOOP
        Begin
            --Pickup the Valid Periodic Load setups Logged today and which are not picked by Other Parallel Process
            Dbg ('inside loop');

            Select * Into tEachRecord From PERIODICLOADLOGTBL_CUSTOM
             Where ProcessStatus = 'N'
               And LogAppDate = ipAppDate
               And Keystring  = ipKeyStringLog
               And Rownum     < 2
             For Update of ProcessStatus;
        Exception
            When No_Data_Found Then
                EXIT;
        End;

        Dbg ('After fetching the data from log table - Record is found');
         --To Avoid Multiple Pickup if database goes down.....
         Update PERIODICLOADLOGTBL_CUSTOM
            Set ProcessStatus = 'R',EndTime = SysDate
         Where ProcessStatus = 'N'
           And LogAppDate           = ipAppDate
           And Keystring            = ipKeyStringLog
           And Referralentitytype   = tEachRecord.Referralentitytype
           And Entityid             = tEachRecord.Entityid
           And Loadid               = tEachRecord.Loadid
           And Fromentitytype       = tEachRecord.Fromentitytype
           --Prakash@FCIS6.5 - HSBC/6.5/ITR1/SCF#144 - 07/02/2007 - Start
           And GroupId              = tEachRecord.GroupId
           And ProductId            = tEachRecord.ProductId
           --Prakash@FCIS6.5 - HSBC/6.5/ITR1/SCF#144 - 07/02/2007 - End
           And Toentitytype         = tEachRecord.Toentitytype;

         Commit;

       Dbg ('After Updating the status to R');
       Dbg ('After Updating the status to R1');


      --Vasuki On 10/Apr/2006 For FCIS6.3  9NT418 Release Start
       If vOldFundId <> tEachRecord.EntityId Then
            --Prakash@FCIS6.5 - HSBC/6.5/144 - 07/02/2007 - Start
            Begin
            --Prakash@FCIS6.5 - HSBC/6.5/144 - 07/02/2007 - End
                Select Nvl(AllocationLag,0) Into VallocLag
                  From TxnProcessingRulesTbl
                 Where FundId = tEachRecord.EntityId
                   And TransactionType = '03'
                   -- sandip starts changes on 01/08/2006 for FCIS 6.4 OASIS
                   --Vipul HSBC java Upgrade Start 
                   --And AuthType='A'
                   --Vipul HSBC java Upgrade End
                   -- sandip starts changes on 01/08/2006 for FCIS 6.4 OASIS
                   And RuleEffectiveDate = (Select RuleeffectiveDate
                                              From FundDemographicsTbl
                                             Where FundId = tEachRecord.EntityId
                                              --Vipul HSBC java Upgrade Start 
                                               --And Authtype = 'A'
                                               And Once_Auth = 'Y'
                                                --Vipul HSBC java Upgrade Start 
                                               And LatestRule <> 0);
            --Prakash@FCIS6.5 - HSBC/6.5/144 - 07/02/2007 - Start
            Exception
                When No_Data_Found Then
                    VallocLag := 0;
            End;
            --Prakash@FCIS6.5 - HSBC/6.5/144 - 07/02/2007 - End

          vOldFundId := tEachRecord.EntityId;
       Dbg ('After Updating the status to R1');
       End If;
       --Vasuki On 10/Apr/2006 For FCIS6.3  9NT418 Release End
            Dbg ('After Updating the status to R2');
        --- Accrual Processing for Each Fund in PeriodicLoadTbl_CUSTOM ---
        BEGIN
            Dbg ('Calling Function sfAccrueTrailingCommission for Fund :'||tEachRecord.EntityId||', Product ID:'||tEachRecord.ProductID);
            IF NOT pkgCalcTrailComm_h_Custom.sfAccrueTrailingCommission (tAccrualNumber
                                                                ,tEachRecord.ReferralEntityType
                                                                ,tEachRecord.EntityId
                                                                ,tEachRecord.LoadId
                                                                ,tEachRecord.FromEntityType
                                                                ,tEachRecord.ToEntityType
                                                                ,tEachRecord.RuleEffectiveFromDate
                                                                ,tEachRecord.LastProcessedAppDate
                                                                ,tEachRecord.LastProcessedDate
                                                                ,tEachRecord.NatureOfLoad
                                                                ,tEachRecord.ActionForLoad
                                                                --Girish, FCIS 5.10.1 LEP Porting, AG CFL Item, 22/Apr/2005, Start
                                                                --,tEachRecord.ProductID
                                                                ,NVL(tEachRecord.ProductID,'UT')
                                                                --Girish, FCIS 5.10.1 LEP Porting, AG CFL Item, 22/Apr/2005, End
                                                                ,ipAppDate
                                                                ,pkKeyString
                                                                ,ipModuleID
                                                                ,tEachRecord.GroupID
                                                                ,tEachRecord.MinHoldingPeriod
                                                                ,tEachRecord.HolidayRuleForNAV
                                                                ,tEachRecord.ReversalDateBasis
                                                                ,tEachRecord.AccrualFrequency
                                                                ,tEachRecord.MFLoadID
                                                                ,tEachRecord.LastAccrualDate
                                                                ,tEachRecord.LastAccrualAppDate
                                                                ,tEachRecord.NextAccrualDate
                                                                ,tEachRecord.TxnPickupBasis
                                                                ,tEachRecord.Intermediary
                                                                ,tEachRecord.RoundOffTruncateForLoad
                                                                ,tEachRecord.NoOfDecimalsForLoad
                                                                ,tEachRecord.ProcessingFreq
                                                                ,tEachRecord.BasisForUnits
                                                                ,tEachRecord.TxnChooseBasis
                                                                ,tErrorCode
                                                                ,tErrorDesc
                                                                ,tErrorProc
                                                                ,tErrorNumber
                                                                ,tSuccessFlag
                                                                --AG/PWT-UT#20a 10/1/2005 start
                                                                ,tEachRecord.vatpercentage
                                                                --AG/PWT-UT#20a 10/1/2005 end
                                                                --Vasuki On 10/Apr/2006 For FCIS6.3  9NT418 Release Start
                                                                ,VallocLag
                                                                --Vasuki On 10/Apr/2006 For FCIS6.3  9NT418 Release End
								--Sandip jain starts changes on 01/08/2006 for FCIS 6.4 OASIS
								,tEachRecord.PriceBasis
								,tEachRecord.PriceComponent
								--Sandip jain End changes on 01/08/2006 for FCIS 6.4 OASIS
								,tEachRecord.RevAccrossMonths --Anil@HSBC-SGP Migration On 27-Nov-2008
								-- IFS1307 - Thulasiram.S  - CR2366 - 25/08/2009 - Start
								,tEachRecord.Aumcalculationcurrency
								,tEachRecord.EXCHANGERATESOURCE
								-- IFS1307 - Thulasiram.S  - CR2366 - 25/08/2009 - End                                              
								--Sai Kumar IFS1347-CR2387-20/01/2010-Start
								,tEachRecord.IncludeDec2000AUM
								,tEachRecord.OnTopLoadID
								,tEachRecord.OnTopMFLoadID
								--Sai Kumar IFS1347-CR2387-20/01/2010-End                                              
																--Thulasiram.S  - CR2447 - 03/03/2011 - Start - OffSystem AUM changes
																,tEachRecord.IncludeOffSystemAUM
																--Thulasiram.S  - CR2447 - 03/03/2011 - End - OffSystem AUM changes

                                              )
            THEN
                Dbg ('-------------- RAISE AccrualProcessInError -----------------');
                RAISE AccrualProcessInError;
            ELSE
                Dbg ('-------------- tErrorCode -----------------'||tErrorCode);

                IF tErrorCode = 'I-NOTOPROCESSED' THEN
                    spinsertaccerrorlog(ipKeyString
                                    ,tAccrualNumber
                                    ,ipAppDate
                                    ,tEachRecord.referralentitytype
                                    ,tEachRecord.entityid
                                    ,tEachRecord.fromentitytype
                                    ,tEachRecord.toentitytype
                                    ,tEachRecord.ruleeffectivefromdate
                                    ,tEachRecord.productid
                                    ,tEachRecord.groupid
                                    ,'I-SUCCESS'
                                    ,'Accrual Skipped For ' || tEachRecord.entityid
                                    ,20056
                                    ,'spFmgPeriodicLoadAccrual'
                                    );
                    Update PERIODICLOADLOGTBL_CUSTOM
                       Set ProcessStatus = 'E',EndTime = SysDate
                    Where ProcessStatus      = 'R'
                      And LogAppDate         = pkAppDate
                      And Keystring          = ipKeyStringLog
                      And ReferralEntityType = tEachRecord.ReferralEntityType
                      And EntityId           = tEachRecord.EntityId
                      And NVL(ProductId,'UT')= NVL(tEachRecord.ProductID,'UT')
                      And LoadId             = tEachRecord.LoadId
                      And FromEntityType     = tEachRecord.FromEntityType
                      --Prakash@FCIS6.5 - HSBC/6.5/ITR1/SCF#144 - 07/02/2007 - Start
                      And GroupId              = tEachRecord.GroupId
                      And ProductId            = tEachRecord.ProductId
                      --Prakash@FCIS6.5 - HSBC/6.5/ITR1/SCF#144 - 07/02/2007 - End
                      And ToEntityType       = tEachRecord.ToEntityType;
                    --Jaison CR#2792 - Start
                    Dbg('If no prices for current cycle then change to next cycle');
                    Dbg('tEachRecord.NextAccrualDate:: ' || tEachRecord.NextAccrualDate);
                    Dbg('tNextAccrualDate:: ' || tNextAccrualDate);
                    tNextAccrualDate_tmp := sfGetNextDate (tEachRecord.NextAccrualDate, tEachRecord.AccrualFrequency);
                    Dbg('tNextAccrualDate:: ' || tNextAccrualDate);
					IF tEachRecord.ProductID IS NULL THEN
						UPDATE PeriodicLoadTbl_CUSTOM a
						   SET LastAccrualAppDate = tEachRecord.NextAccrualDate,
							   LastAccrualDate = tEachRecord.NextAccrualDate,
							   NextAccrualDate = tNextAccrualDate_tmp
						 WHERE ReferralEntityType = tEachRecord.ReferralEntityType
						   AND EntityId = tEachRecord.EntityId
						   AND LoadId = tEachRecord.LoadId
						   AND FromEntityType = tEachRecord.FromEntityType
						   AND ToEntityType = tEachRecord.ToEntityType
						   AND RuleEffectiveFromDate = tEachRecord.RuleEffectiveFromDate
						   AND Groupid = tEachRecord.Groupid
						   --Vipul@Java Upgrade 12-Aug-2016 Start
						   --AND RuleEnabled = 1
						   AND RECORD_STAT = 'O'
						   --Vipul@Java Upgrade 12-Aug-2016 End
						   And NatureOfLoad In ('AOE', 'AOF')
						   And AccrualFrequency = 'M'
						   And 0 <> tMonthlyTcAcc
						   And Not Exists (Select 1 From PERIODICLOADACCTBL_CUSTOM b Where b.EntityId = tEachRecord.EntityId
																					And b.LoadId = tEachRecord.LoadId
																					And b.Groupid = tEachRecord.Groupid
																					/*
																					And b.ReferralEntityType = tEachRecord.ReferralEntityType
																					And b.FromEntityType = tEachRecord.FromEntityType
																					And b.ToEntityType = tEachRecord.ToEntityType
																					And b.NatureOfLoad In ('AOE', 'AOF')
																					And b.ProductID = tEachRecord.ProductID
																					*/
																					)
						   ;
					ELSIF tEachRecord.ProductID IS NOT NULL THEN
						UPDATE PeriodicLoadTbl_CUSTOM a
						   SET LastAccrualAppDate = tEachRecord.NextAccrualDate,
							   LastAccrualDate = tEachRecord.NextAccrualDate,
							   NextAccrualDate = tNextAccrualDate_tmp
						 WHERE ReferralEntityType = tEachRecord.ReferralEntityType
						   AND EntityId = tEachRecord.EntityId
						   AND LoadId = tEachRecord.LoadId
						   AND FromEntityType = tEachRecord.FromEntityType
						   AND ToEntityType = tEachRecord.ToEntityType
						   AND RuleEffectiveFromDate = tEachRecord.RuleEffectiveFromDate
						   --Vipul@Java Upgrade 12-Aug-2016 Start
						   --AND RuleEnabled = 1
						   AND RECORD_STAT = 'O'
						   --Vipul@Java Upgrade 12-Aug-2016 End
						   AND ProductID = tEachRecord.ProductID
						   AND Groupid = tEachRecord.Groupid
						   And NatureOfLoad In ('AOE', 'AOF')
						   And AccrualFrequency = 'M'
						   And 0 <> tMonthlyTcAcc
						   And Not Exists (Select 1 From PERIODICLOADACCTBL_CUSTOM b Where b.EntityId = tEachRecord.EntityId
																					And b.LoadId = tEachRecord.LoadId
																					And b.Groupid = tEachRecord.Groupid
																					/*
																					And b.ReferralEntityType = tEachRecord.ReferralEntityType
																					And b.FromEntityType = tEachRecord.FromEntityType
																					And b.ToEntityType = tEachRecord.ToEntityType
																					And b.NatureOfLoad In ('AOE', 'AOF')
																					And b.ProductID = tEachRecord.ProductID
																					*/
																					)
						   ;
					END IF;
                    --Jaison CR#2792 - End


                ELSE
                					
                    IF tEachRecord.AccrualFrequency = 'D' THEN
                        v_TillDate := ipAppDate;
                    ELSE
                        v_TillDate := tEachRecord.NextAccrualDate;
                    END IF;

                    Dbg ('-------------------- Adjustment Tracking -------------------');
                    --- Adjustment Tracking ---
                    -- AG/Live#37 06/05/2005 Start
                    --Jayalakshmi Start 24-Jan-2006 FCIS6.2 HSBC Changes for removing dependency on AFSSPECIFIC clientcountry parameter.
                    --If pkgclientctrystructures.pkafsspecific != 0 Then
                    /*****Commented as the Accruals are not moved to Histry in AFS
                    If pkgclientctrystructures.pkHierarchyTrailComm != 0 Then
                    --Jayalakshmi End 24-Jan-2006 FCIS6.2 HSBC Changes for removing dependency on AFSSPECIFIC clientcountry parameter.
                        IF NOT pkgCalcTrailComm_h_Custom.sfadjustmenttracking(ipAppDate
                                                                    ,v_TillDate
                                                                    ,tAccrualNumber
                                                                    ,ipModuleID
                                                                    ,tEachRecord.EntityID
                                                                    ,tEachRecord.LastAccrualDate
                                                                    ,tEachRecord.MinHoldingPeriod
                                                                    ,tErrorCode
                                                                    ,tErrorDesc
                                                                    ,tErrorNumber
                                                                    ,tErrorProc
                                                                    ) THEN
                            Raise AccrualProcessInError;
                        END IF;
                    End If ;
                    *****/
                    -- AG/Live#37 06/05/2005 End
                    --- Updating Last Accrual Date, Last Accrual App Date and Next Accrual date
                    --- For the successful accruals
                    
                    --Vasuki On 06/Oct/2008 for Issue#1716 Start
                    /*
                    tLastAccrualDate := tEachRecord.LastAccrualDate;
                    tDiff := 1;
                    WHILE NOT tDiff < 0 LOOP
                        tLastAccrualDate := sfGetNextDate (tLastAccrualDate, tEachRecord.AccrualFrequency);
                        tNextAccrualDate := sfGetNextDate (tLastAccrualDate, tEachRecord.AccrualFrequency);
                        tDiff := ipAppDate - tNextAccrualDate;
                    END LOOP;
                    */
                    
					Select Max(Accrualdate) Into tLastAccrualDate
					From PERIODICLOADACCTBL_CUSTOM
					Where EntityId  = tEachRecord.EntityId
					  And   LoadId  = tEachRecord.LoadId
					--Sandip start on 08/01/2009 for IFS1307 SFR#9
					AND FromEntityType = tEachRecord.FromEntityType
					AND ToEntityType = tEachRecord.ToEntityType
					AND ReferralEntityType = tEachRecord.ReferralEntityType
					AND Groupid   = tEachRecord.Groupid
					And ProductId = tEachRecord.ProductId
					--Sandip End on 08/01/2009 for IFS1307 SFR#9
					  And LatestRule<>0
					  And AccrualAppdate = ipAppDate;
					  
					If tLastAccrualDate Is Not Null Then
					--Vasuki On 06/Oct/2008 for issue#1716 End
					
						tLastAccrualAppDate := ipAppDate;
						tNextAccrualDate := sfGetNextDate (tLastAccrualDate, tEachRecord.AccrualFrequency);

						Dbg ('Last Accrual Date : '||TO_CHAR(tLastAccrualDate,'DD/MM/YYYY'));
						Dbg ('Last Accrual App Date : '||TO_CHAR(tLastAccrualAppDate,'DD/MM/YYYY'));
						Dbg ('Next Accrual Date : '||TO_CHAR(tNextAccrualDate,'DD/MM/YYYY'));

						IF tEachRecord.ProductID IS NULL THEN
							UPDATE PeriodicLoadTbl_CUSTOM
							   SET LastAccrualAppDate = tLastAccrualAppDate,
								   LastAccrualDate = tLastAccrualDate,
								   NextAccrualDate = tNextAccrualDate
							 WHERE ReferralEntityType = tEachRecord.ReferralEntityType
							   AND EntityId = tEachRecord.EntityId
							   AND LoadId = tEachRecord.LoadId
							   AND FromEntityType = tEachRecord.FromEntityType
							   AND ToEntityType = tEachRecord.ToEntityType
							   AND RuleEffectiveFromDate = tEachRecord.RuleEffectiveFromDate
							   --Sandip start on 08/01/2009 for IFS1307 SFR#9
							   AND Groupid = tEachRecord.Groupid
							   --Sandip End on 08/01/2009 for IFS1307 SFR#9
							   --Vipul@Java Upgrade 12-Aug-2016 Start
							   --AND RuleEnabled = 1;
							   AND RECORD_STAT = 'O';
							   --Vipul@Java Upgrade 12-Aug-2016 End
						ELSIF tEachRecord.ProductID IS NOT NULL THEN
							UPDATE PeriodicLoadTbl_CUSTOM
							   SET LastAccrualAppDate = tLastAccrualAppDate,
								   LastAccrualDate = tLastAccrualDate,
								   NextAccrualDate = tNextAccrualDate
							 WHERE ReferralEntityType = tEachRecord.ReferralEntityType
							   AND EntityId = tEachRecord.EntityId
							   AND LoadId = tEachRecord.LoadId
							   AND FromEntityType = tEachRecord.FromEntityType
							   AND ToEntityType = tEachRecord.ToEntityType
							   AND RuleEffectiveFromDate = tEachRecord.RuleEffectiveFromDate
							   --Vipul@Java Upgrade 12-Aug-2016 Start
							   --AND RuleEnabled = 1
							   AND RECORD_STAT = 'O'
							   --Vipul@Java Upgrade 12-Aug-2016 End
								--Sandip start on 08/01/2009 for IFS1307 SFR#9
							   --AND ProductID = tEachRecord.ProductID;
							   AND ProductID = tEachRecord.ProductID
							   AND Groupid = tEachRecord.Groupid
								--Sandip End on 08/01/2009 for IFS1307 SFR#9
							   ;
						END IF;

						spinsertaccerrorlog(ipKeyString
											,tAccrualNumber
											,ipAppDate
											,tEachRecord.referralentitytype
											,tEachRecord.entityid
											,tEachRecord.fromentitytype
											,tEachRecord.toentitytype
											,tEachRecord.ruleeffectivefromdate
											,tEachRecord.productid
											,tEachRecord.groupid
											,'I-SUCCESS'
											,'Accrual Completed For ' || tEachRecord.entityid
											,20056
											,'spFmgPeriodicLoadAccrual'
											);
						Dbg ('--------After Inserting into spinsertaccerrorlog-----------');

					--Vasuki On 06/Oct/2008 for issue#1716 Start
					End If;
					--Vasuki On 06/Oct/2008 for issue#1716 End

						Update PERIODICLOADLOGTBL_CUSTOM
						   Set ProcessStatus = 'C',EndTime = SysDate
						Where ProcessStatus      = 'R'
						  And LogAppDate         = pkAppDate
						  And Keystring          = ipKeyStringLog
						  And ReferralEntityType = tEachRecord.ReferralEntityType
						  And EntityId           = tEachRecord.EntityId
						  And NVL(ProductId,'UT')= NVL(tEachRecord.ProductID,'UT')
						  And LoadId             = tEachRecord.LoadId
						  And FromEntityType     = tEachRecord.FromEntityType
						  --Prakash@FCIS6.5 - HSBC/6.5/ITR1/SCF#144 - 07/02/2007 - Start
						  And GroupId              = tEachRecord.GroupId
						  And ProductId            = tEachRecord.ProductId
						  --Prakash@FCIS6.5 - HSBC/6.5/ITR1/SCF#144 - 07/02/2007 - End
						  And ToEntityType       = tEachRecord.ToEntityType;

					--Pooja Sharma@HSBC PROD HSSIS-16860 Changes 08-Sep-2020 Starts
					 DBG('ALL REC MARKED IN PERIODICLOADLOGTBL_CUSTOM AS COMPLETE');
					IF TLASTACCRUALDATE IS NULL THEN
						DBG('HERE BECAUSE LAST ACC DATE IS NULL');
						tCount := Null;			
						SELECT 	COUNT(1)
						INTO 	tCount
						FROM	PERIODICLOADLOGTBL_CUSTOM
						WHERE 	PROCESSSTATUS      = 'C'
						AND 	LOGAPPDATE         = PKAPPDATE
						AND 	KEYSTRING          = IPKEYSTRINGLOG
						AND 	REFERRALENTITYTYPE = TEACHRECORD.REFERRALENTITYTYPE
						AND 	ENTITYID           = TEACHRECORD.ENTITYID
						AND 	NVL(PRODUCTID,'UT')= NVL(TEACHRECORD.PRODUCTID,'UT')
						AND 	LOADID             = TEACHRECORD.LOADID
						AND 	FROMENTITYTYPE     = TEACHRECORD.FROMENTITYTYPE
						AND 	GROUPID            = TEACHRECORD.GROUPID
						AND 	PRODUCTID          = TEACHRECORD.PRODUCTID
						AND 	TOENTITYTYPE       = TEACHRECORD.TOENTITYTYPE;
						DBG('tCount'||tCount);						
						IF tCount <> 0 THEN
						DBG('IN HERE TO GET LAST ACC DATE ');
							SELECT	NEXTACCRUALDATE
							INTO	tLastAccDate
							FROM 	PERIODICLOADTBL_CUSTOM
							WHERE	REFERRALENTITYTYPE 		= TEACHRECORD.REFERRALENTITYTYPE
							AND 	ENTITYID 				= TEACHRECORD.ENTITYID
							AND 	LOADID 					= TEACHRECORD.LOADID
							AND 	FROMENTITYTYPE 			= TEACHRECORD.FROMENTITYTYPE
							AND 	TOENTITYTYPE 			= TEACHRECORD.TOENTITYTYPE
							AND 	RULEEFFECTIVEFROMDATE 	= TEACHRECORD.RULEEFFECTIVEFROMDATE
							AND 	GROUPID 				= TEACHRECORD.GROUPID
							AND 	RECORD_STAT 			= 'O';
							
							DBG('tLastAccDate'||tLastAccDate);
							tLastAccAppDate := IPAPPDATE;
							tNextAccDate 	:= SFGETNEXTDATE (tLastAccDate, TEACHRECORD.ACCRUALFREQUENCY);
							
							DBG('tLastAccAppDate'||tLastAccAppDate);
							DBG('tNextAccDate'||tNextAccDate);
							DBG('GOING TO UPDATE THE PERIODICLOADTBL_CUSTOM');
							UPDATE	PERIODICLOADTBL_CUSTOM
							SET 	LASTACCRUALAPPDATE 		= tLastAccAppDate,
								LASTACCRUALDATE 			= tLastAccDate,
								NEXTACCRUALDATE 			= tNextAccDate
							WHERE 	REFERRALENTITYTYPE 		= TEACHRECORD.REFERRALENTITYTYPE
							AND 	ENTITYID 				= TEACHRECORD.ENTITYID
							AND 	LOADID 					= TEACHRECORD.LOADID
							AND 	FROMENTITYTYPE 			= TEACHRECORD.FROMENTITYTYPE
							AND 	TOENTITYTYPE 			= TEACHRECORD.TOENTITYTYPE
							AND 	RULEEFFECTIVEFROMDATE 	= TEACHRECORD.RULEEFFECTIVEFROMDATE
							AND 	GROUPID 				= TEACHRECORD.GROUPID
							AND 	RECORD_STAT 			= 'O';
							DBG('UPDATED THE PERIODICLOADTBL_CUSTOM');
							
						END IF;
					END IF;
					--Pooja Sharma@HSBC PROD HSSIS-16860 Changes 08-Sep-2020
               
                END IF;--tErrorCode

                COMMIT;

            END IF;

        EXCEPTION
            WHEN AccrualProcessInError THEN
                tErrorCounter := tErrorCounter + 1;

                ROLLBACK;

                DELETE FROM PERIODICLOADACCTBL_CUSTOM
                 WHERE ReferralEntityType = tEachRecord.ReferralEntityType
                   AND EntityId = tEachRecord.EntityId
                   AND AccrualAppDate = ipAppDate
                   --Start Changes, Lakshmi Narayana L. on 04-Feb-2004 for Periodic Load Maintenance Changes FCIS 6.0-PID:9NT290-AG/PWT-UT/20a
                   AND LoadId = tEachRecord.LoadId
                   AND FromEntityType = tEachRecord.FromEntityType
                   AND ToEntityType = tEachRecord.ToEntityType;
                  --End Changes, Lakshmi Narayana L. on 04-Feb-2004 for Periodic Load Maintenance Changes FCIS 6.0-PID:9NT290-AG/PWT-UT/20a

                spinsertaccerrorlog(ipKeyString
                                    ,tAccrualNumber
                                    ,ipAppDate
                                    ,tEachRecord.referralentitytype
                                    ,tEachRecord.entityid
                                    ,tEachRecord.fromentitytype
                                    ,tEachRecord.toentitytype
                                    ,tEachRecord.ruleeffectivefromdate
                                    ,tEachRecord.productid
                                    ,tEachRecord.groupid
                                    ,tErrorCode
                                    ,tErrorDesc
                                    ,tErrorNumber
                                    ,tErrorProc
                                    );

                Update PERIODICLOADLOGTBL_CUSTOM
                   Set ProcessStatus = 'E',EndTime = SysDate
                Where ProcessStatus      = 'R'
                  And LogAppDate         = pkAppDate
                  And Keystring          = ipKeyStringLog
                  And ReferralEntityType = tEachRecord.ReferralEntityType
                  And EntityId           = tEachRecord.EntityId
                  And NVL(ProductId,'UT')= NVL(tEachRecord.ProductID,'UT')
                  And LoadId             = tEachRecord.LoadId
                  And FromEntityType     = tEachRecord.FromEntityType
                  --Prakash@FCIS6.5 - HSBC/6.5/ITR1/SCF#144 - 07/02/2007 - Start
                  And GroupId              = tEachRecord.GroupId
                  And ProductId            = tEachRecord.ProductId
                  --Prakash@FCIS6.5 - HSBC/6.5/ITR1/SCF#144 - 07/02/2007 - End
                  And ToEntityType       = tEachRecord.ToEntityType;

                COMMIT;
        END;
    END LOOP;
    Dbg('Counter Value : '||tErrorCounter);
    --- If there is no ERROR while processing accruals for all the funds
    IF tErrorCounter > 0 THEN

        spInsertResultTbl ('I-WARNING'
                            ,''
                            ,'Trailing Commission Accrual Not Completed for '|| to_char(tErrorCounter)||' Funds'
                            ,'spFmgPeriodicLoadAccrual'
                            ,ipKeystring
                            ,20060
                            );
    END IF;

    COMMIT;

EXCEPTION
    WHEN UnsuccessfulRun THEN
        ROLLBACK;
        --Delete From AsyncProcessTbl Where Activity = 'TCACCRUALEXEC';
        Dbg('Counter Value : ');
        Dbg('When UnsuccessfulRun spProcessTrailcomAcc_h_custom' || SUBSTR (sqlerrm, 1, 210));
        spInsertResultTbl(tErrorCode
                            ,NULL
                            ,tErrorDesc
                            ,tErrorProc
                            ,ipKeyString
                            ,tErrorNumber
                            );


        Update PERIODICLOADLOGTBL_CUSTOM
           Set ProcessStatus = 'E',EndTime = SysDate
        Where ProcessStatus      = 'R'
          And LogAppDate         = pkAppDate
          And Keystring          = ipKeyStringLog;

        COMMIT;
    WHEN OTHERS THEN
        ROLLBACK;
        Dbg('When others spProcessTrailcomAcc_h_custom' || SUBSTR (sqlerrm, 1, 215));
        spInsertResultTbl('E-SQLERR'
                            ,NULL
                            ,SUBSTR (sqlerrm, 1, 255)
                            ,'spFmgPeriodicLoadAccrual'
                            ,ipKeyString
                            ,20058);

        --- After Unsuccessful run ---
        --Delete From AsyncProcessTbl Where Activity = 'TCACCRUALEXEC';

        Update PERIODICLOADLOGTBL_CUSTOM
           Set ProcessStatus = 'E',EndTime = SysDate
        Where ProcessStatus      = 'R'
          And LogAppDate         = pkAppDate
          And Keystring          = ipKeyStringLog;

        COMMIT;
END spProcessTrailcomAcc_h_custom;
/
