create or replace PROCEDURE SpAgyUpdClg_h_Custom
(
	ipTransactionNumber    			ClearingTbl.TransactionNumber%TYPE,
	ipClearingDate      			ClearingTbl.ClearingDate%TYPE,
	ipClearingStatus        		ClearingTbl.ClearingStatus%TYPE,
	ipAuthStatus        			ClearingTbl.Auth_Stat%TYPE,
	ipRemarks           			ClearingTbl.Remarks%TYPE,
	ipMode          				NUMBER,  --(1-Normal,2-Auth,3-Normal+Auth(AutoAuth))
	ipCountUpdateSerial     		ClearingTbl.Mod_No%TYPE,
	ipAppDate           			SysparamTbl.DateToday%TYPE,
	ipModuleID						UserProfileTbl.ModuleID%TYPE,
	ipMakerID           			ClearingTbl.Maker_ID%TYPE,
	ipMakerDate         			ClearingTbl.Maker_Dt_Stamp%TYPE,
	ipKeyString         			SpResultTbl.KeyString%TYPE,
	ipCommit            			BOOLEAN 									:= TRUE
	,opSettled          	IN OUT  BOOLEAN
	,ipClearingLevel      			ClearingTempTbl.ClearingLevel%TYPE 			DEFAULT NULL
	,ipCheckStatus        			ClearingTempTbl.CheckStatus%TYPE 			DEFAULT NULL
	,ipSysReferenceNumber  			TxnsettlementTbl.SysreferenceNumber%TYPE 	DEFAULT NULL
	,ipSIID  				IN 		SIMasterTbl.SIID%TYPE 						DEFAULT NULL
)
IS
/*------------------------------------------------------------------------------------------
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright ©  1995 - 2015  Oracle and/or its affiliates.  All rights reserved.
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


/***************************************************************************************************
STORED PROCEDURE         : SpAgyUpdClg_h_Custom
PURPOSE                  : UPDATE Clearing Table Information. If cheque rejected for
                           an allocated transaction, THEN insert an amendment record
                            for the correspoding transaction.
ARGUMENTS                : Transaction NUMBER, BankCode, BranchCode,ChequeCurrency,
                           ChequeNumber, ChequeDate, ChequeAmount,ClearingDate, ClearingStatus,
                           Mod_No, AppDate, Maker_ID, Maker_Dt_Stamp, keystring
RETURN VALUE             : None
STORED PROCEDURES/
FUNCTIONS CALLED         : utpks_utdtxn01_main, spInsertResult
TABLES ACCESSED          : UnitHolderFundTbl, ClearingTbl ConsolidatedTxnTbl, EscrowTbl
ERROR CODES              : E-BGNTXN, E-COMMIT, E-UPDATE, E-RECUPD, E-RECALDEL
PARAMETERS               : None
AUTHOR                   : Gomathy Srinivasan
DATE CREATED             : 30/9/94
CHANGE LOG               : IS 4.0 related Changes.
                        1. Changed all the input arguments and Variable declarations
                        to Table.Column%TYPE.
                        2. Added two new input parameters. ipAppDate, ipDraweeBranchCode
                         and ipChequeCurrency
                        3. Changed all the references made to IPOSubscriptionTbl
                         and SubscriptionTbl to
                           ConsolidatedTxnTbl.
                        4. NoOfUnitholders UPDATE removed for cheque/Transfer/CreditCard
                         on par with cash
                         since this happens during allocation.
                        5. Call Function to insert INTO ConsolidatedTxnTbl and clearingtbl for
                           Rejected already alloted cheques.

**  Changed by              : Priya Chellaiya
**  Change date             : 10-02-2001
**  Purpose of change       : FCIS4.5 STR1 - SCF#164

**  Changed by              : Jai Mohan V
**  Change date             : 26-02-2013
**  Purpose of change       : 9NT1588 :: FCIS 12.0.1.0.0_SUPPORT - Legacy Issue SFR#14

**  Last Modified By        : Salonee Madan
**  Last Modified On        : 20-May-2016
**  Last Modified Reason    : FCIS_12.1.0.0.0$HSBCHK_R1 - HSBC Migration
**  Search String           : FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing
****************************************************************************************************/



--Declare local variables


tAuditTrailId           		AuditTrailHdrTbl.AuditTrailId%TYPE;
gERROR              			INT;
gROWCOUNT               		INT;
tSpResultTblRec         		SpResultTbl%ROWTYPE;
tClearingTblRec         		ClearingTbl%ROWTYPE;
tTransactionNumber      		ConsolidatedTxnTbl.TransactionNumber%TYPE;
tCountUpdateSerial      		ConsolidatedTxnTbl.Mod_No%TYPE;
tCriteria               		VARCHAR2(2000);
tUnitsAlloted           		ConsolidatedTxnTbl.UnitsAlloted%TYPE;
tMode							NUMBER;
strErrorCode        			SpResultTbl.ErrorCode%TYPE;
strErrorMsg         			SpResultTbl.Description%TYPE;
numErrorNumber      			SpResultTbl.ErrorNumber%TYPE;
tBrokerCount        			NUMBER := 1;
tDeliveryEntityID   			EntityBaseTbl.EntityID%TYPE;
tDeliveryEntityType 			EntityBaseTbl.EntityType%TYPE;

tRuleAtFreq          			ClientCtryTbl.FunctionApplicable%TYPE;
tSIAutoTerminationCounter    	TxnProcessingRulesTbl.SIAutoTerminationCounter%TYPE;
tConsSIAutoCounter            	SIMasterTbl.ConsSIAutoCounter%TYPE; --Abhishek SFR#144 FCIS 9.1 ITR1
tConsSIPaymntRejCnter           SIMasterTbl.ConsSIPaymntRejCnter%TYPE ;--Abhishek SFR#144 FCIS 9.1 ITR1
tSIPaymentRejectionCounter      SIMasterTbl.SIPaymentRejectionCounter%TYPE;
pkgError 						spResultTbl%ROWTYPE;

tResult                 		BOOLEAN;--Rakhi /Added Changes for Kernel FCIS8.4/02-02-2009
tSIDesc      					SIMasterTbl.SIDescription%TYPE :=NULL; --Rakhi FCIS91 ITR1 SCF#168

l_utdtxn01   					pkgTransactionBll.ty_TxnType;
p_status 						VARCHAR2(1);

--FCIS_12.3.0.0.0$HSBCHK_R2 :: ITR2 R2 :: #71 :: Sujith Gopi] ::10-Aug-2016 Starts
tCLEARERDATE					ClearingTbl.CLEARERDATE%Type;
tCLEARERID						ClearingTbl.CLEARERID%Type;
--FCIS_12.3.0.0.0$HSBCHK_R2 :: ITR2 R2 :: #71 :: Sujith Gopi] ::10-Aug-2016 Ends

--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
/*
tConsolidatedTxnTblRec is replaced by l_utdtxn01.v_consolidatedtxntbl
tTxnCertRecord is replaced by l_utdtxn01.v_transactioncerttbl
tDeliveryTblRec is replaced by l_utdtxn01.v_txndeliverytbl
tTxnAddInfoData is replaced by pkgTransactionBll.pkgTxnAddInfo
tTxnSettlementTbl is replaced by l_utdtxn01.v_txnsettlementtbl
ipReversalCode is replaced by pkgReversalCode
*/
pkgReversalCode					ClearingTbl_Custom.ReversalCode%TYPE DEFAULT NULL;
--Sushree@HSBC FCIS 6.5 UAT/1551 Start
tHSBCSpecific					ClientCtryTbl.FunctionApplicable%TYPE;
--Sushree@HSBC FCIS 6.5 UAT/1551 End
--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End

--Declare CURSOR to get the txn details
tUKTxnStatus					NUMBER;--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint17:: Manish Agrawal :: 8720 ::17-June-2019
CURSOR 	c_ConsolidatedTxnDtls
IS
SELECT 	*
FROM 	ConsolidatedTxnTbl
WHERE	TransactionNumber 	= ipTransactionNumber;

CURSOR 	c_TxnDeliveryDetails(cp_TransactionNumber    TxnDeliveryTbl.TransactionNumber%TYPE)
IS
SELECT 	EntityID
FROM 	TxnDeliveryTbl
WHERE 	TransactionNumber 	= cp_TransactionNumber;

CURSOR 	c_CountUpdSerial
IS
--FCIS_12.3.0.0.0$HSBCHK_R2 :: ITR2 R2 :: #71 :: Sujith Gopi] ::10-Aug-2016 Starts
--SELECT 	Mod_No
SELECT 	Mod_No,CLEARERDATE,CLEARERID
--FCIS_12.3.0.0.0$HSBCHK_R2 :: ITR2 R2 :: #71 :: Sujith Gopi] ::10-Aug-2016 Ends
FROM 	ClearingTbl
WHERE 	TransactionNumber 	= ipTransactionNumber;

CURSOR 	CurAging(TransactionNumber_IN    AgeingTbl.TransactionNumber%TYPE)
IS
SELECT 	SUM(UnitsAlloted) UnitsAlloted, FundID, UnitholderID,ProductID, PolicyNumber
,UNITSCLASSIFICATION
FROM 	AgeingTbl
WHERE 	LinkTransactionNumber 	= TransactionNumber_IN
GROUP BY FUNDID, UNITHOLDERID,PRODUCTID, POLICYNUMBER
,UNITSCLASSIFICATION;
CURSOR 	c_TxnSettlementTbl(TransactionNumber_In    ConsolidatedTxnTbl.TransactionNumber%TYPE)
IS
SELECT	*
FROM 	TxnSettlementTbl
WHERE   TransactionNumber	= TransactionNumber_In
AND     Auth_Stat   		= 'A';

tCount                      NUMBER(5) := 0;
blnSettleTxn                BOOLEAN     := False;
tClearingDate               ClearingTbl.ClearingDate%TYPE;
--9NT1588 - Legacy Issue - SFR#14 - BEGIN
blnresult                   BOOLEAN :=TRUE;
--9NT1588 - Legacy Issue - SFR#14 - End
--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Starts
tKYCTXN	ClientCtrytbl.FunctionApplicable%Type; 
--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Ends

CURSOR 	c_TxnInfo(TxnNumber_In   ConsolidatedTxnTbl.TransactionNumber%TYPE)
IS
SELECT	TransactionNumber
FROM    AgeingTbl
WHERE	LinkTransactionNumber			<> TransactionNumber
AND 	LinkTransactionNumber 			= TxnNumber_In
AND 	SUBSTR(TransactionNumber,1,2) 	= '03'
GROUP 	BY TransactionNumber
HAVING 	SUM(UnitsAlloted) 				<> 0;

--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::Start
--tUHKYCReceived            UnitHolderDetailTbl.AllKYCReceived%TYPE;
tUHKYCReceived            KycTrackingDetTbl_Custom.AllKYCReceived%TYPE;
tKYCAmcId                 FundDemographicsTbl.AmcId%TYPE;
--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::End
--FCIS_14.4.0.0.0$HSBCHK_Sprint_19::Chandrakanth B::BSTA-7551::03-Mar-2021::Start
tPaidDateSameAsSettlementDate	EntityBaseTbl.AutoSettleSwitch%TYPE;
--FCIS_14.4.0.0.0$HSBCHK_Sprint_19::Chandrakanth B::BSTA-7551::03-Mar-2021::End
--Sriram@UAT/1413 Changes 15-APR-21 Starts
tUPDPAIDDTOSETDT		ClientCtryAMCTbl_Custom.FunctionApplicable%TYPE := 0;
tAutoClearingProcess	B_ModeOfPaymentTbl.AutoClearingProcess%TYPE := 0;
--Sriram@UAT/1413 Changes 15-APR-21 Ends
PROCEDURE Dbg(p_msg VARCHAR2)  IS
	l_Msg     VARCHAR2(32767);
BEGIN
	l_Msg := 'SpAgyUpdClg_h_Custom ==>'||p_Msg;
	Debug.Pr_Debug('UT' ,l_Msg);
END Dbg;

BEGIN
	Dbg('SP At start of SpAgyUpdClg_h_Custom');
	DBG('Begining of SpAgyUpdClg_h_Custom Clearing Status is ' || ipClearingStatus);
	DBG('Begining of SpAgyUpdClg_h_Custom Clearing Level is ' || ipClearingLevel);
	DBG('Begining of SpAgyUpdClg_h_Custom Check Status is ' || ipCheckStatus);
	DBG('Begining of SpAgyUpdClg_h_Custom SysReferenceNumber is ' || ipSysReferenceNumber);
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
	--HSBC Fix 1299
	SAVEPOINT TxnClg;
	pkgReversalCode	:= pkgChqClearing_h_Custom.pkgReversalCode;
	DBG('pkgReversalCode : ' || pkgReversalCode);
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 :: 25-JUL-2019 UKTA-10355 ::  Tanu Shree :: Starts
	spCmnCheckClientCtry('SKIPTXNKYC',tKYCTXN,PkgGlobal.ModuleId);
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 :: 25-JUL-2019 UKTA-10355 ::  Tanu Shree :: Ends
	IF(ipClearingStatus NOT IN('CLG', 'CRU') AND(ipClearingStatus IS NOT NULL)) THEN
		--Call spinsertresulttbl
		spInsertResultTbl('E-INVCLGTY','','','SpAgyUpdClg_h_Custom', ipKeyString,20022);
		RETURN;
	END IF;

	IF c_ConsolidatedTxnDtls%ISOPEN THEN
		CLOSE c_ConsolidatedTxnDtls;
	END IF;

	FOR EachTxn IN c_ConsolidatedTxnDtls
	LOOP
		l_utdtxn01.v_consolidatedtxntbl	:= EachTxn;
	END LOOP;
	--FCIS_14.4.0.0.0$HSBCHK_Sprint_19::Chandrakanth B::BSTA-7551::03-Mar-2021::Start
	BEGIN
		SELECT 	Nvl(A.AutoSettleSwitch,'N')
		INTO 	tPaidDateSameAsSettlementDate
		FROM 	EntityBaseTbl A, FundDemographicsTbl B
		WHERE	A.EntityID		= B.AmcID
		AND		A.EntityID 		= l_utdtxn01.v_consolidatedtxntbl.SourceEntityID
		AND 	A.EntityType 	= 'M'
		AND 	B.FundID 		=  l_utdtxn01.v_consolidatedtxntbl.FundID
		AND 	B.LatestRule 	<> 0
		AND 	B.FundEnabled 	<> 0;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			tPaidDateSameAsSettlementDate      	:= 'N';
			DBG('No Fund Details are Found '||l_utdtxn01.v_consolidatedtxntbl.FundID);
            spInsertResultTbl('E-NOTFOUND','EntityBaseTbl','Entity Details are Not Found','SpAgyUpdClg_h_Custom', ipKeyString,20051);
		WHEN OTHERS THEN
			tPaidDateSameAsSettlementDate      	:= 'N';
			DBG('No Fund Details are Found '||l_utdtxn01.v_consolidatedtxntbl.FundID);
            spInsertResultTbl('E-NOTFOUND','EntityBaseTbl','Entity Details are Not Found','SpAgyUpdClg_h_Custom', ipKeyString,20051);
	END;
	--FCIS_14.4.0.0.0$HSBCHK_Sprint_19::Chandrakanth B::BSTA-7551::03-Mar-2021::End
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint17:: Manish Agrawal :: 8720 ::17-June-2019 :: Start
	spcmncheckclientctry('UKTXNSTATUS',tUKTxnStatus,PkgGlobal.ModuleID);
	if ipClearingStatus ='CLG' AND tUKTxnStatus <> 0 Then
		For EachTxn IN c_TxnSettlementTbl(ipTransactionNumber) Loop
			if NVL(EachTxn.settlementStatus,'N')='N' Then
				DBG('EachTxn.settlementStatus '||EachTxn.settlementStatus);
				DBG('EachTxn.SettlementDuedate '||EachTxn.SettlementDuedate);
				DBG('EachTxn.PaidDate '||EachTxn.PaidDate);
				DBG('ipAppDate '||ipAppDate);
				DBG('ipClearingDate '||ipClearingDate);
				If NVL(EachTxn.SettlementDuedate, ipAppDate + 1) > ipAppDate OR ipClearingDate > ipAppDate OR NVL(EachTxn.PaidDate,ipAppDate) > ipAppDate Then
					spInsertResultTbl('I-SUCCESS','','Success',NVL(tTransactionNumber, ' '), ipKeyString,20056);--FCIS_12.4.0.0.0$HSBCUKTA-Sprint18:: UAT/242::Manish Agrawal:: 03-Jul-2019
					Return;
				End If;
			End If;
		End Loop;
	End If;
	IF c_TxnSettlementTbl%ISOPEN THEN
		CLOSE c_TxnSettlementTbl;
	END IF;
	--FCIS_12.4.0.0.0$HSBCUKTA_R6-Sprint17:: Manish Agrawal :: 8720 ::17-June-2019 :: Ends
	FOR EachTxn IN c_TxnDeliveryDetails(l_utdtxn01.v_consolidatedtxntbl.TransactionNumber)
	LOOP
		tDeliveryEntityID 				:= EachTxn.EntityID;
	END LOOP;

	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
	----AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-LIVE5.10/89 - 30-May-2005 - Start)
	IF ipClearingStatus = 'CRU' AND NVL(l_utdtxn01.v_consolidatedtxntbl.TransactionSubType, '~') = 'M' THEN
		spInsertResultTbl('E-FMTXNREV','','FM Position Trades cannot be Payment Rejected, only reversals are allowed','SpAgyUpdClg_h_Custom', ipKeyString,20022);
		RETURN;
	END IF;
	----AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-LIVE5.10/89 - 30-May-2005 - End)

	--Sushree@HSBC FCIS 6.5 UAT/1551 Start
	SpCmnCheckClientCtry('HSBCSPECIFIC',tHSBCSpecific,ipModuleID);
	--Sushree@HSBC FCIS 6.5 UAT/1551 end

	--Sushree@HSBC FCIS 6.5 UAT/1551 Start
	IF tHSBCSpecific = 0 THEN
	--Sushree@HSBC FCIS 6.5 UAT/1551 End
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
		--Start: Shirish Retro AFS FCIS5.4 UAT/213 24/02/2004
		--Prathish@AFS 5.4 UAT/213 - 08-Dec-2003 - Start
		IF sfFmgIsHoliday(TO_CHAR(ipClearingDate,'dd/mm/yyyy'),l_utdtxn01.v_consolidatedtxntbl.FundID,'F') THEN
			spInsertResultTbl('E-CLGDTHOLIDAY','','Clearing Date should not be a Holiday','SpAgyUpdClg_h_Custom', ipKeyString,20233);
			RETURN;
		END IF;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
	--Sushree@HSBC FCIS 6.5 UAT/1551 Start
	END IF;
	--Sushree@HSBC FCIS 6.5 UAT/1551 End
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End

	IF l_utdtxn01.v_consolidatedtxntbl.DeliveryOption = 'P' THEN
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
		--Praveen@HSBC FCIS6.5 UAT/3016 - Start
		--tDeliveryEntityType 			:= 'G';
		tDeliveryEntityType 			:= 'Q';
		--Praveen@HSBC FCIS6.5 UAT/3016 - End
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
	ELSIF l_utdtxn01.v_consolidatedtxntbl.DeliveryOption = 'C' THEN
		tDeliveryEntityType 			:= 'S';
	ELSIF l_utdtxn01.v_consolidatedtxntbl.DeliveryOption = 'A' THEN
		tDeliveryEntityType 			:= 'L';
	ELSIF l_utdtxn01.v_consolidatedtxntbl.DeliveryOption = 'F' THEN
		tDeliveryEntityType 			:= 'L';
	END IF;

	IF c_CountUpdSerial%ISOPEN THEN
		CLOSE c_CountUpdSerial;
	END IF;

	FOR EachClearingRec IN c_CountUpdSerial
	LOOP
		tCountUpdateSerial				:= EachClearingRec.Mod_No;
		--FCIS_12.3.0.0.0$HSBCHK_R2 :: ITR2 R2 :: #71 :: Sujith Gopi] ::10-Aug-2016 Starts
		tCLEARERDATE					:= 	EachClearingRec.CLEARERDATE;
		tCLEARERID						:= 	EachClearingRec.CLEARERID;
		--FCIS_12.3.0.0.0$HSBCHK_R2 :: ITR2 R2 :: #71 :: Sujith Gopi] ::10-Aug-2016 Ends
	END LOOP;

	IF NVL(ipClearingLevel,'~') <> 'S' THEN
		DBG('CountUpdateSerial111' || ipCountUpdateSerial);
		DBG('CountUpdateSerial222' || tCountUpdateSerial);
		--fcis 9.2 itr starts--
		/*IF ipCountUpdateSerial <> tCountUpdateSerial THEN
			--ROLLBACK;--fcis 9.2 itr SFR#11816726
			DBG('Mod_No' || ipCountUpdateSerial);
			spInsertResultTbl('E-RECUPD','ClearingTbl','Record already updated by other user','SpAgyUpdClg_h_Custom', ipKeyString,20042);
			RETURN;
		END IF;*/--fcis 9.2 itr ends--
	END IF;
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
	--check with above code, whether the following is required or not
	--Jayita start changes for FCIS6.5 HSBC_RS_7.1
	--If NVL(ipClearingLevel,'~') <> 'S' THEN
	--Jayita end changes for FCIS6.5 HSBC_RS_7.1
    DBG('CountUpdateSerial111' || ipCountUpdateSerial);
    DBG('CountUpdateSerial222' || tCountUpdateSerial);
    IF ipCountUpdateSerial <> tCountUpdateSerial THEN
    --Jacob 06/May/1999 91B12/STR1/73 End
		--hsbc fix 1299
        ROLLBACK to TxnClg;
        DBG('CountUpdateSerial' || ipCountUpdateSerial);
        -- 4.5 Start
        --spInsertResultTbl('E-RECUPD','ClearingTbl','','SpAgyUpdClg_h_Custom', ipKeyString,20042);
        spInsertResultTbl('E-RECUPD','ClearingTbl','Record already updated by other user','SpAgyUpdClg_h_Custom', ipKeyString,20042);
        -- 4.5 End
        RETURN;
    END IF;
	--Jayita start changes for FCIS6.5 HSBC_RS_7.1
	--END IF;
	--Jayita end changes for FCIS6.5 HSBC_RS_7.1
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End

	DBG(ipTransactionNumber || ' in spAhyUpdClg');
	tMode := NVL(ipMode,3);

	/* Insert PreImage INTO Audit Trail*/
	tCriteria:= 'TransactionNumber = '||''''||ipTransactionNumber||'''';
	DBG(' Before Calling Anitha');
	DBG(' ipClearingStatus ' || ipClearingStatus);

	DBG(' After Audit Trail');

	IF ipClearingStatus IS NULL THEN
		DBG('If Clearing Status IS NULL @@@');
		BEGIN

			DBG('Clearing Status IS NULL');
			UPDATE 	ConsolidatedTxnTbl
			SET 	Mod_No 				= Mod_No + 1
			WHERE 	TransactionNumber 	= ipTransactionNumber;
			DBG('After Updation of ConsolidatedTxnTbl');
		EXCEPTION
			WHEN OTHERS THEN
			--ROLLBACK;--fcis 9.2 itr SFR#11816726
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
			--hsbc fix 1299
			ROLLBACK to TxnClg;
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
			DBG('ConsolidatedTxnTbl in OTHERS');
			spInsertResultTbl('E-UPDATE','ConsolidatedTxnTbl1',SUBSTR(SQLERRM, 1,80),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
			RETURN;
		END;

		/* UPDATE Record in ClearingTbl using input record */
		BEGIN
			DBG('ClearingTbl is Updated1111');
			UPDATE	ClearingTbl
			SET 	TransactionNumber = ipTransactionNumber
					,ClearingDate =(SELECT ClearingDate FROM ConsolidatedTxnTbl WHERE TransactionNumber = ipTransactionNumber)
					,ClearingStatus = DECODE(ClearingStatus,'CLG','CLG','CRU','CRU',ipClearingStatus)
					,Mod_No = ipCountUpdateSerial + 1
					,Maker_ID = NULL
					,Maker_Dt_Stamp = NULL
					,Auth_Stat = DECODE(ipClearingLevel,'S','U',NULL)
                    ,ClearerID = DECODE(ipClearingLevel,'S',ipMakerID,NULL)
                    ,ClearerDate = DECODE(ipClearingLevel,'S',ipAppDate,NULL)
            WHERE     TransactionNumber = ipTransactionNumber;
        EXCEPTION
            WHEN OTHERS THEN
            --ROLLBACK;--fcis 9.2 itr SFR#11816726
            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
            --hsbc fix 1299
            ROLLBACK to TxnClg;
            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
            DBG('ClearingTbl in OTHERS');
            spInsertResultTbl('E-UPDATE','ClearingTbl1',SUBSTR(SQLERRM, 1,80),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
            RETURN;
        END;

        BEGIN
            IF ipClearingLevel = 'S' THEN
                DBG('Entered here to UPDATE the txnsettlementtbl 111');
                DBG('ipTransactionNumber 111: '||ipTransactionNumber);
                DBG('ipSysReferenceNumber 111: '||ipSysReferenceNumber);
                DBG('ipCheckStatus 111: '||ipCheckStatus);
                UPDATE  TxnSettlementTbl
                SET     LastModifiedUser            = ipMakerID,
                        LastModifiedDate            = ipAppDate,
                        Mod_No                         = Mod_No+1 , --ipCountUpdateSerial + 1, --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1411 :: Javeed ::3-Aug-2016
                        ClearingStatus              = ipClearingStatus,
                        CheckStatus                 = ipCheckStatus,
						PaidDate                    = Trunc(ipClearingDate)--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1411 :: Javeed ::3-Aug-2016
                WHERE   TransactionNumber           = NVL(ipTransactionNumber,'~')
                AND     SysReferenceNumber          = NVL(ipSysReferenceNumber,'~')
                AND     Auth_Stat                    = 'A'
                AND     PaymentStatus               <> 'I'
                AND     PaidDate                    IS NULL
                AND     SubPaymentMode              IS NOT NULL
                AND     PaymentMode                 IS NOT NULL
                AND     NVL(SettlementStatus,'N')   = 'N';
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
            --ROLLBACK;--fcis 9.2 itr SFR#11816726
            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
            --hsbc fix 1299
            ROLLBACK to TxnClg;
            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
            DBG('TxnSettlementTbl updation in OTHERS');
            spInsertResultTbl('E-UPDATE','TxnSettlementTbl',SUBSTR(SQLERRM, 1,80),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
            RETURN;
        END;
    END IF;

    DBG('BEFORE ipClearingStatus IS NOT NULL **************' );
    /* UPDATE clearing date and count upd ser in the transaction table */
    IF ipClearingStatus IS NOT NULL THEN
        DBG('If ipClearingStatus IS NOT NULL@@@@'||ipClearingStatus);
        DBG('tMode@@@: '||tMode);
    /* UPDATE Record in ClearingTbl using input record */
        BEGIN
            DBG('aFTER ipClearingStatus IS NOT NULL **************' );
            DBG('TmODE = ' || TO_CHAR(tMode));
            DBG('ipAuthStatus = ' || ipAuthStatus);
            IF NOT opSettled THEN
                DBG('Before Collecting Data INTO pkgTxnInformation');
                pkgSettlementProcess.pkgTxnInformation.RefType                  := l_utdtxn01.v_consolidatedtxntbl.RefType;        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016
                pkgSettlementProcess.pkgTxnInformation.TransactionNumber        := l_utdtxn01.v_consolidatedtxntbl.TransactionNumber;
                pkgSettlementProcess.pkgTxnInformation.ReferenceNumber          := l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber;
                pkgSettlementProcess.pkgTxnInformation.UnitholderID             := l_utdtxn01.v_consolidatedtxntbl.UnitholderID;
                pkgSettlementProcess.pkgTxnInformation.TransactionDate          := l_utdtxn01.v_consolidatedtxntbl.TransactionDate;
                pkgSettlementProcess.pkgTxnInformation.FundID                   := l_utdtxn01.v_consolidatedtxntbl.FundID;
                pkgSettlementProcess.pkgTxnInformation.TransactionCurrency      := l_utdtxn01.v_consolidatedtxntbl.TransactionCurrency;
                pkgSettlementProcess.pkgTxnInformation.TransactionMode          := l_utdtxn01.v_consolidatedtxntbl.TransactionMode;
                pkgSettlementProcess.pkgTxnInformation.Sourceid                 := l_utdtxn01.v_consolidatedtxntbl.Sourceid;
                pkgSettlementProcess.pkgTxnInformation.TransactionCurrencyAmount:= l_utdtxn01.v_consolidatedtxntbl.TransactionCurrencyAmount;
                pkgSettlementProcess.pkgTxnInformation.ExchangeRateApplied      := l_utdtxn01.v_consolidatedtxntbl.ExchangeRateApplied;
                pkgSettlementProcess.pkgTxnInformation.AmountApplied            := l_utdtxn01.v_consolidatedtxntbl.AmountApplied;
                pkgSettlementProcess.pkgTxnInformation.TransactionType          := l_utdtxn01.v_consolidatedtxntbl.TransactionType;
                pkgSettlementProcess.pkgTxnInformation.AllotedFlag              := l_utdtxn01.v_consolidatedtxntbl.AllotedFlag;
                pkgSettlementProcess.pkgTxnInformation.GrossOrNet               := l_utdtxn01.v_consolidatedtxntbl.GrossOrNet;
                pkgSettlementProcess.pkgTxnInformation.SettlementAmtinTxnCcy    := l_utdtxn01.v_consolidatedtxntbl.SettlementAmtinTxnCcy;
                pkgSettlementProcess.pkgTxnInformation.PolicyNumber             := l_utdtxn01.v_consolidatedtxntbl.PolicyNumber;
                pkgSettlementProcess.pkgTxnInformation.ProvisionalFlag          := l_utdtxn01.v_consolidatedtxntbl.ProvisionalFlag;
                pkgSettlementProcess.pkgTxnInformation.Settlementamtinfbccy     := l_utdtxn01.v_consolidatedtxntbl.Settlementamtinfbccy;
                pkgSettlementProcess.pkgTxnInformation.ClearingDate             := l_utdtxn01.v_consolidatedtxntbl.ClearingDate;
                pkgSettlementProcess.pkgTxnInformation.Mod_No       := ipCountUpdateSerial;
                DBG('Getting the Fund Base Currency For the Transaction ');
                BEGIN
                    SELECT  FundBaseCurrency
                    INTO    l_utdtxn01.v_vw_constxntbl.FundBasecurrency
                    FROM    FundDemographicsTbl
                    WHERE   FundID              = l_utdtxn01.v_consolidatedtxntbl.FundID
                    --AND     Auth_Stat           = 'A'
					AND ONCE_AUTH ='Y' AND RECORD_STAT ='O'
                    AND     RuleEffectiveDate   = ( SELECT  Max(RuleEffectiveDate)
                                                    FROM    FundDemographicsTbl
                                                    WHERE   FundID              = l_utdtxn01.v_consolidatedtxntbl.FundID
													--Kiran Karar : J2EEUK Change : 6-July-2020 : Starts
                                                    --AND     Auth_Stat           = 'A'
													AND ONCE_AUTH ='Y' AND RECORD_STAT ='O'
													--Kiran Karar : J2EEUK Change : 6-July-2020 : Ends
                                                    AND     RuleEffectiveDate   <= l_utdtxn01.v_consolidatedtxntbl.TransactionDate
                                                   );

                    DBG('pkgSettlementProcess.pkgTxnInformation.FundBasecurrency '||l_utdtxn01.v_vw_constxntbl.FundBasecurrency);
                EXCEPTION
                    WHEN No_Data_Found THEN
                        DBG('No Fund Details are Found '||l_utdtxn01.v_consolidatedtxntbl.FundID);
                        spInsertResultTbl('E-NOTFOUND','FundDemographicsTbl','Fund Details are Not Found','SpAgyUpdClg_h_Custom', ipKeyString,20051);
                        RETURN;
                END;
                pkgSettlementProcess.pkgTxnInformation.PaymentMode              := l_utdtxn01.v_consolidatedtxntbl.PaymentMode;
                pkgSettlementProcess.pkgTxnInformation.SubPaymentMode           := l_utdtxn01.v_consolidatedtxntbl.SubPaymentMode;
                DBG('Data Collected INTO pkgTxnInformation');
                blnSettleTxn    := FALSE;
            ELSE
                DBG('Settlement Amount is already matching with Payment Amount');
                DBG('Just Settle the Transaction ');
                blnSettleTxn    := TRUE;
            END IF;
            --Raman Ends Changes on 25-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9

            IF tMode = 1 THEN --(Normal clearing - No Auth)
                DBG('Entered here@@@@');
                DBG('Entered here ipClearingStatus@@@@' ||ipClearingStatus);
                DBG('ipTransactionNumber 222: '||ipTransactionNumber);
                 DBG('ipSysReferenceNumber 222: '||ipSysReferenceNumber);
                DBG('ipCheckStatus 111: '||ipCheckStatus);
                UPDATE    ClearingTbl
                SET        ClearingDate             = ipClearingDate
                        ,ClearerID                = ipMakerID
                        ,ClearerDate             = TO_DATE((TO_CHAR(ipAppDate,'mm-dd-yyyy') || TO_CHAR(sfGetLocalTime(Pkgglobal.ModuleID),'HH24:MI:SS')),'MM-DD-YYYYHH24:MI:SS') --ipAppDate
                        ,Mod_No                 = ipCountUpdateSerial + 1
                        ,ClearingStatus         = NULL
                        ,Auth_Stat                = DECODE(ipClearingStatus,'CLG','U','CRU','R',NULL)
                        ,Remarks                 = ipRemarks
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                        --Kiran Start Retro For HSBC-SGP Migration on 04/08/2008 >>
                        --Vasuki@AFS-UAT5.5/430 On 06/Sep/2004 Start
                        --,Reversalcode            = pkgReversalCode
                        --Vasuki@AFS-UAT5.5/430 On 06/Sep/2004 End
                        --Kiran End   Retro For HSBC-SGP Migration on 04/08/2008 <<
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                WHERE     TransactionNumber         = ipTransactionNumber;

                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                UPDATE    ClearingTbl_Custom
                SET        Reversalcode         = pkgReversalCode
                WHERE     TransactionNumber    = ipTransactionNumber;
                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End

                IF ipClearingLevel = 'S' THEN
                    IF ipClearingStatus = 'CRU' THEN
                        UPDATE  TxnSettlementTbl
                        SET     LastModifiedUser            = ipMakerID,
                                LastModifiedDate            = ipAppDate,
                                Mod_No                         = Mod_No+1, --ipCountUpdateSerial + 1, --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1411 :: Javeed ::3-Aug-2016
                                ClearingStatus              = ipClearingStatus,
                                PaidDate                    = Trunc(ipClearingDate),
                                SettlementStatus            = 'R',
                                Paid                        = 0
                                ,CheckStatus                = 'R'
                        WHERE   TransactionNumber           = ipTransactionNumber
                        AND     SysReferenceNumber          = ipSysReferenceNumber
                        AND     Auth_Stat                    = 'A';
                    ELSE
                        UPDATE  TxnSettlementTbl
                        SET     LastModifiedUser            = ipMakerID,
                                LastModifiedDate            = ipAppDate,
                                Mod_No                         = Mod_No+1, --ipCountUpdateSerial + 1, --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1411 :: Javeed ::3-Aug-2016
                                ClearingStatus              = ipClearingStatus,
                                PaidDate                    = Trunc(ipClearingDate),
                                SettlementStatus            = 'S'
                                ,CheckStatus                = DECODE(ipClearingStatus,'CLG','C',ipCheckStatus)
                        WHERE   TransactionNumber           = ipTransactionNumber
                        AND     SysReferenceNumber          = ipSysReferenceNumber
                        AND     Auth_Stat                    = 'A'
                        AND     PaymentStatus               <> 'I'
                        AND     PaidDate                    IS NULL        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016
                        AND     SubPaymentMode              IS NOT NULL
                        AND     PaymentMode                 IS NOT NULL
                        AND     NVL(SettlementStatus,'N')   = 'N';
                    END IF;
                 END IF;
                DBG('NUMBER of Rows Updated in TxnSettlementTbl '||SQL%Rowcount);
            ELSIF tMode = 2 THEN
                IF ipAuthStatus = 'A' THEN
                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                --Maruthi@HSBC FICS 6.5 UAT/1168 -Starts 26-06-07
                    IF ipClearingLevel = 'S' THEN
                        BEGIN
                            DBG('Before Updating TxnSettlementTbl');
                            IF ipClearingStatus = 'CRU' THEN
                                DBG('Before Updating TxnSettlementTbl111');
                                UPDATE     TxnSettlementTbl
                                SET     LastModifiedUser             = ipMakerID,
                                        LastModifiedDate             = ipAppDate,
                                        Mod_No                         = Mod_No+1 , --ipCountUpdateSerial + 1, --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1411 :: Javeed ::3-Aug-2016
                                        ClearingStatus                = ipClearingStatus,
                                        PaidDate                    = Trunc(ipClearingDate),
                                        SettlementStatus            = 'R',
                                        Paid                        = 0,
                                        CheckStatus                 = 'R'
                                WHERE     TransactionNumber             = ipTransactionNumber
                                --AND    Auth_Stat                     = 'A'
                                AND     SysReferenceNumber          = ipSysReferenceNumber;
                                DBG('NUMBER of Rows Updated in TxnSettlementTbl111 '||SQL%Rowcount);
                            ELSE
                                DBG('Before Updating TxnSettlementTbl2');
                                UPDATE     TxnSettlementTbl
                                SET     LastModifiedUser             = ipMakerID,
                                        LastModifiedDate             = ipAppDate,
                                        Mod_No                         = Mod_No+1 , -- ipCountUpdateSerial + 1, --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1411 :: Javeed ::3-Aug-2016
                                        ClearingStatus                = ipClearingStatus,
                                        PaidDate                    = Trunc(ipClearingDate),
                                        SettlementStatus            = 'S'
                                        ,CheckStatus                = 'C'
                                WHERE     TransactionNumber             = ipTransactionNumber
                                --AND      Auth_Stat                     = 'A'
                                AND        PaymentStatus                <> 'I'
                                AND        SubPaymentMode                IS NOT NULL
                                AND        PaymentMode                    IS NOT NULL
                                AND        NVL(SettlementStatus,'N')     = 'N'
                                AND     SysReferenceNumber          = ipSysReferenceNumber;
                                DBG('NUMBER of Rows Updated in TxnSettlementTbl2 '||SQL%Rowcount);
                            END IF;


                        EXCEPTION
                            WHEN OTHERS THEN
                            --hsbc fix 1299
                            ROLLBACK to TxnClg;
                            DBG('TxnSettlementTbl in OTHERS');
                            spInsertResultTbl('E-UPDATE','TxnSettlementTbl',SUBSTR(SQLERRM, 1,250),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                            RETURN;
                        END;
                    ELSE
                    --Maruthi@HSBC FICS 6.5 UAT/1168 -Ends 26-06-07
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                        BEGIN
                            DBG('Before Updating TxnSettlementTbl');
                            IF ipClearingStatus = 'CRU' THEN
                                DBG('Before Updating TxnSettlementTbl111');
                                UPDATE  TxnSettlementTbl
                                SET     LastModifiedUser            = ipMakerID,
                                        LastModifiedDate            = ipAppDate,
                                        Mod_No                      = ipCountUpdateSerial + 1,
                                        ClearingStatus              = ipClearingStatus,
                                        PaidDate                    = Trunc(ipClearingDate),
                                        SettlementStatus            = 'R',
                                        Paid                        = 0
                                        ,CheckStatus                = 'R'
                                WHERE   TransactionNumber           = ipTransactionNumber
                                AND     Auth_Stat                   = 'A';
                            ELSE
                                DBG('Before Updating TxnSettlementTbl2');
                                UPDATE  TxnSettlementTbl
                                SET     LastModifiedUser            = ipMakerID,
                                        LastModifiedDate            = ipAppDate,
                                        Mod_No                      = ipCountUpdateSerial + 1,
                                        ClearingStatus              = ipClearingStatus,
                                        PaidDate                    = Trunc(ipClearingDate),
                                        SettlementStatus            = 'S'
                                        ,CheckStatus                = 'C'
                                WHERE   TransactionNumber           = ipTransactionNumber
                                AND     Auth_Stat                   = 'A'
                                AND     PaymentStatus               <> 'I'
                                AND     PaidDate                    IS NULL
                                AND     SubPaymentMode              IS NOT NULL
                                AND     PaymentMode                 IS NOT NULL
                                AND     NVL(SettlementStatus,'N')   = 'N';
                            END IF;
                            DBG('NUMBER of Rows Updated in TxnSettlementTbl '||SQL%Rowcount);
                        EXCEPTION
                            WHEN OTHERS THEN
                            --ROLLBACK;--fcis 9.2 itr SFR#11816726
                            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                            --hsbc fix 1299
                            ROLLBACK to TxnClg;
                            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                            DBG('TxnSettlementTbl in OTHERS');
                            spInsertResultTbl('E-UPDATE','TxnSettlementTbl',SUBSTR(SQLERRM, 1,250),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                            RETURN;
                        END;
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                    END IF; --Maruthi@HSBC FICS 6.5 UAT/1168 -Starts 26-06-07
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                    --In case if Transaction is rejected THEN irrespective of Payment Settlement the whole transaction will
                    --be Rejected
                    DBG('ipTransactionNumber = '||ipTransactionNumber);
                    tSpResultTblRec.ErrorCode   := 'I-SUCCESS';
                    tSpResultTblRec.ErrorNumber := 20056;
                    tSpResultTblRec.Description := 'Activity Completed Successfully';

                    IF NOT blnSettleTxn AND NVL(ipClearingStatus,'CLG') <> 'CRU' THEN
                        IF pkgSettlementProcess.sfCheckSettlementStatus(
                                                                            ipTransactionNumber
                                                                            ,tSpResultTblRec.ErrorCode
                                                                            ,tSpResultTblRec.ErrorNumber
                                                                            ,tSpResultTblRec.Description
                                                                            ,tSpResultTblRec.ProcedureName
                                                                            ,ipModuleID
                                                                        )
                        THEN
                            blnSettleTxn    :=  TRUE;
                            DBG('blnSettleTxn is SET to TRUE');
                        ELSE
                            blnSettleTxn    := FALSE;
                            DBG('blnSettleTxn is SET to FALSE');
                        END IF;
                        DBG('tSpResultTblRec.ErrorCode    = '||tSpResultTblRec.ErrorCode);
                        DBG('tSpResultTblRec.Description  = '||tSpResultTblRec.Description);
                        opSettled   := blnSettleTxn;
                    ELSE
                        opSettled   := TRUE;
                    END IF;

					DBG('ipClearingStatus '||ipClearingStatus);
                    IF blnSettleTxn OR ipClearingStatus = 'CRU' THEN
					 DBG('blnSettleTxn OR ipClearingStatus = CRU ~ ClearerID '||l_utdtxn01.v_consolidatedtxntbl.CHECKER_ID);
					 DBG('blnSettleTxn OR ipClearingStatus = CRU ~ ClearerDate '||l_utdtxn01.v_consolidatedtxntbl.CHECKER_DT_STAMP);
                        UPDATE     ClearingTbl
                        SET     AuthorizerID         = ipMakerID
                                ,AuthorizerDate        = TO_DATE((TO_CHAR(ipAppDate,'mm-dd-yyyy') || TO_CHAR(sfGetLocalTime(Pkgglobal.ModuleID),'HH24:MI:SS')),'MM-DD-YYYYHH24:MI:SS') --ipAppDate
                                ,Mod_No             = ipCountUpdateSerial + 1
                                ,ClearingStatus     = ipClearingStatus
                                ,Auth_Stat             = 'A'
                                ,Remarks             = ipRemarks
                                ,Once_Auth             = 'Y'
                                --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R2 :: #72 :: Javeed ::10-Aug-2016 Start
								--FCIS_12.3.0.0.0$HSBCHK_R2 :: ITR2 R2 :: #71 :: Sujith Gopi] ::10-Aug-2016 Starts
                                --,ClearerID             = ipMakerID
                                --,ClearerDate           = TO_DATE((TO_CHAR(ipAppDate,'mm-dd-yyyy') || TO_CHAR(sfGetLocalTime(Pkgglobal.ModuleID),'HH24:MI:SS')),'MM-DD-YYYYHH24:MI:SS') --ipAppDate
								,ClearerID             = tCLEARERID
                                ,ClearerDate           = tCLEARERDATE
								--FCIS_12.3.0.0.0$HSBCHK_R2 :: ITR2 R2 :: #71 :: Sujith Gopi] ::10-Aug-2016 Ends
							    --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R2 :: #72 :: Javeed ::10-Aug-2016 Start
                                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                                --Kiran Start Retro For HSBC-SGP Migration on 04/08/2008 >>
                                --Vasuki@AFS-UAT5.5/430 On 06/Sep/2004 Start
                                --,Reversalcode         = pkgReversalCode
                                --Vasuki@AFS-UAT5.5/430 On 06/Sep/2004 End
                                --Kiran End   Retro For HSBC-SGP Migration on 04/08/2008 <<
                                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                        WHERE     TransactionNumber    = ipTransactionNumber;

                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                        UPDATE    ClearingTbl_Custom
                        SET        Reversalcode         = pkgReversalCode
                        WHERE     TransactionNumber    = ipTransactionNumber;
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End

                        -- This is outside the below if since the below if considers only the alloted transactions
                        UPDATE    ConsolidatedTxnTbl
                        SET     ClearingDate         = Trunc(ipClearingDate),
                                Mod_No                 = Mod_No + 1
                        WHERE    TransactionNumber    = ipTransactionNumber;

                        IF (ipClearingStatus = 'CLG' OR ipClearingStatus = 'CRU') AND l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = 'Y' THEN
                            UPDATE     ConsolidatedTxnTbl
                            SET        ProvisionalFlag        = DECODE(ipClearingStatus,'CLG','C','CRU','R',ProvisionalFlag)
                            --Mod_No = Mod_No + 1
                            WHERE     TransactionNumber     = ipTransactionNumber;

                            IF ipClearingStatus = 'CLG' THEN
                                UPDATE     UHBalLedgerTbl
                                SET        Settled             = 'Y'
                                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                                --Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
                                        ,Settlementdate        =(SELECT    MAX(Trunc(PaidDate))
                                                                FROM    TxnSettlementTbl
                                                                WHERE    TransactionNumber     = ipTransactionNumber
                                                                AND     SettlementStatus    = 'S'
                                                                --AND     Auth_Stat            = 'A'
                                                            )
                            --Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
                            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                                WHERE     TransactionNumber     = ipTransactionNumber;
                            /*
							PKGUPDATESETTLEMENTFORACCRUAL.SPINSERTSETTLEMENTUPDATE(IPTRANSACTIONNUMBER,
                                                           L_UTDTXN01.V_CONSOLIDATEDTXNTBL.DATEALLOTED,
                                                           TSETTLEMENTDATE,
                                                           IPAPPDATE,
                                                           STRERRORCODE,
                                                           STRERRORMSG);
							*/
                            END IF;--ipClearingStatus
                        END IF;

                        --If the subscription is cleared (all other existing checks over)
                        IF ipClearingStatus = 'CLG' THEN
                        -- Abhishek Resetting the Counter back to zero for Consecutive payment rejection Starts FCIS 9.1 ITR1 SFR#144
                            IF l_utdtxn01.v_consolidatedtxntbl.RefType = '41' THEN
                                            UPDATE SIMasterTbl
                                            SET ConsSIPaymntRejCnter = 0
                                            WHERE SIID=l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber
                                            and Auth_Stat='A';

                            END IF;
                            -- Abhishek Resetting the Counter back to zero for Consecutive payment rejection Ends FCIS 9.1 ITR1 SFR#144
              --FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::Start
	      --SELECT     NVL(AllKYCReceived,0)
                --            INTO     tUHKYCReceived
                --            FROM       UnitHolderDetailTbl
                --            WHERE      UnitholderID     = l_utdtxn01.v_consolidatedtxntbl.UnitholderID
                --            AND        ROWNUM             = 1;
                            SELECT   AmcID
                            INTO   tKYCAmcId
                            FROM   FundDemographicsTbl 
                            WHERE  FundID     =  l_utdtxn01.v_consolidatedtxntbl.FundID
                            AND   LatestRule   <> 0;
                           --FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::Start
                           BEGIN
                           --FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::End
                            SELECT   distinct  NVL(AllKYCReceived,0)
                            INTO     tUHKYCReceived
                            FROM       KycTrackingDetTbl_Custom
                            WHERE      EntityID     = l_utdtxn01.v_consolidatedtxntbl.UnitholderID
                            AND        EntityType = 'U'
                            AND        AmcID = tKYCAmcId;
                            --AND        ROWNUM             = 1;
                           --FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::Start
                           EXCEPTION
                                WHEN NO_DATA_FOUND THEN
                                     tUHKYCReceived	 :=	0;
                                WHEN OTHERS THEN
                                     tUHKYCReceived	 :=	0;
                           END;
                           --FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::End
              --FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::End
                            DBG('tUHKYCReceived1 = '||tUHKYCReceived||'~~'||l_utdtxn01.v_consolidatedtxntbl.AllotedFlag||'~~'||l_utdtxn01.v_consolidatedtxntbl.KYCReceived);
							--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Starts
							--IF l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = 'Y' AND l_utdtxn01.v_consolidatedtxntbl.KYCReceived = 1 AND tUHKYCReceived = 1 THEN
							IF l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = 'Y' AND ((l_utdtxn01.v_consolidatedtxntbl.KYCReceived = 1 AND tUHKYCReceived = 1)
							OR (tKYCTXN <> 0))THEN
							--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Ends
                                UPDATE     ConsolidatedTxnTbl
                                SET        TxnCompleted        = 'Y',
                                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                                        --Maruthi@HSBC FCIS 6.5\1558  PROD --Starts 22-Apr-08
                                        --CompletionDate    = ipClearingDate
                                         CompletionDate        = ipAppDate
                                        --Maruthi@HSBC FCIS 6.5\1558  PROD --Starts 22-Apr-08
                                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                                WHERE    TransactionNumber    = ipTransactionNumber;
                                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                                --Vazeem@fHSBC FCIS6.3 UAT/332 Start (This auto confirmation is not required)
                                --If the above is TRUE THEN loop through all linked redemptions
                                /*FOR EACHTXN IN c_TxnInfo(ipTransactionNumber)
                                LOOP
                                    spFmgConfirmRedemption(NULL,NULL,NULL,ipAppDate,ipMakerid,1,ipKeyString,ipModuleID,EACHTXN.TransactionNumber,'N');

                                    SELECT ErrorCode,Description,ErrorNumber
                                    INTO tSpresultTblRec.ErrorCode,tSpresultTblRec.Description,tSpresultTblRec.ErrorNumber
                                    FROM spResultTbl
                                    WHERE KeyString = ipKeystring;
                                    --If any redemption confirmation FAILS
                                    IF  tSpresultTblRec.ErrorCode <> 'I-SUCCESS' THEN
                                        DBG('ErrorDesc ' || tSpresultTblRec.Description);
                                --Vazeem@HSBC FCIS6.3 UAT/999 Start
                                        --ROLLBACK;--fcis 9.2 itr SFR#11816726
                                        spInsertResultTbl('E-UPDATE','ConsolidatedTxnTbl',SUBSTR(SQLERRM, 1,250),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                                        RETURN;
                                    END IF;
                                END LOOP;*/
                                --KYC received is TRUE and transaction is alloted THEN UPDATE ConsolidatedTxnTbl SET TxnCompleted='Y'
                                --Vazeem@HSBC FCIS6.3 UAT/332 End
                                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                            END IF;
                        END IF;

                        IF ipClearingStatus = 'CRU' AND l_utdtxn01.v_consolidatedtxntbl.RefType = '41'  THEN
                            DBG('inside si condition------>');
                            BEGIN
                                UPDATE     SIMasterTbl
                                SET     SIPaymentRejectionCounter     = NVL(SIPaymentRejectionCounter,0) + 1, --Rakhi Added NVL Condition
                                        ConsSIPaymntRejCnter        = NVL(ConsSIPaymntRejCnter,0)+1 -- Abhishek incremented for Consecutive Rejection FCIS 9.1 ITR1 SFR#144
                                WHERE     SIID                        = l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber
                                AND     Auth_Stat                    = 'A';

                                spCmnCheckClientCtry ('SIRULEATFREQ',tRuleAtFreq,ipModuleID);
                                DBG('SIRULEATFREQ------>'||tRuleAtFreq);
                                IF tRuleAtFreq <> 0 THEN
                                    DBG('truleatfreq11------>'||tRuleAtFreq);
                                    SELECT     SIAutoTerminationCounter,ConsSIAutoCounter
                                    INTO     tSIAutoTerminationCounter,tConsSIAutoCounter
                                    FROM     FundSIFreqDetailsTbl a,FundDemographicsTbl b
                                    WHERE     a.FundID            = b.FundID
                                    AND        a.FundID            = l_utdtxn01.v_consolidatedtxntbl.FundID
                                    AND     a.TransactionType    = l_utdtxn01.v_consolidatedtxntbl.TransactionType
                                    AND     b.Auth_Stat            = 'A'
                                    AND        b.Record_Stat         = 'O'
                                    AND     b.Once_Auth            = 'Y'
                                    AND     a.RuleEffectiveDate    = b.RuleEffectiveDate
                                    AND     b.LatestRule        <> 0;
                                    DBG('tautoterminationsallowed11------>'||tSIAutoTerminationCounter);
                                ELSE
                                    DBG('truleatfreq222------>'||tRuleAtFreq);
                                    BEGIN
                                        SELECT     SIAutoTerminationCounter,ConsSIAutoCounter
                                        INTO     tSIAutoTerminationCounter,tConsSIAutoCounter
                                        FROM     SIMasterTbl
                                        WHERE     SIID             = l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber
                                        --Debjyoti: HSBC PROD 14.7/HSSIS-32642 : 12-DEC-2023 Starts
                                        AND     LatestRule        <> 0
                                        --Debjyoti: HSBC PROD 14.7/HSSIS-32642 : 12-DEC-2023 Ends
                                        AND     Auth_Stat        = 'A';
                                    EXCEPTION
                                        WHEN OTHERS THEN
                                        DBG('WHEN OTHERS :SELECT SIAutoTermCntr');
                                    END;
                                    DBG('tautoterminationsallowed22------>'||tSIAutoTerminationCounter);
                                END IF;

                                IF tSIAutoTerminationCounter IS NULL AND tConsSIAutoCounter IS NULL THEN
                                DBG('hsbcspecific------>'||tRuleAtFreq);
                                BEGIN--Debjyoti: HSBC PROD 14.7/HSSIS-32642 : 12-DEC-2023 Starts
                                    SELECT    SIAutoTerminationCounter,ConsSIAutoCounter
                                    INTO     tSIAutoTerminationCounter,tConsSIAutoCounter
                                    FROM     FundInvestmentAccountSITbl a,FundDemographicsTbl b
                                    WHERE     a.FundID            = b.FundID
                                    AND        a.FundID            = l_utdtxn01.v_consolidatedtxntbl.FundID
                                    AND     a.TransactionType    = l_utdtxn01.v_consolidatedtxntbl.TransactionType
                                    AND     b.Auth_Stat            = 'A'
                                    AND     b.Record_Stat         = 'O'
                                    AND     b.Once_Auth         = 'Y'
                                    AND     a.RuleEffectiveDate    = b.RuleEffectiveDate
                                    AND     b.LatestRule        <> 0;
                                    DBG('hsbcspecific------>'||tSIAutoTerminationCounter);
                                --Debjyoti: HSBC PROD 14.7/HSSIS-32642 : 12-DEC-2023 Starts
                                EXCEPTION
                                    WHEN OTHERS THEN
                                        DBG('Inside WHEN OTHERS');
                                        DBG('tSIAutoTerminationCounter------>'||tSIAutoTerminationCounter);
                                        DBG('tConsSIAutoCounter------>'||tConsSIAutoCounter);
                                END;
                                --Debjyoti: HSBC PROD 14.7/HSSIS-32642 : 12-DEC-2023 Ends
                                END IF;

                                BEGIN
                                    SELECT     SIPaymentRejectionCounter,ConsSIPaymntRejCnter
                                    INTO     tSIPaymentRejectionCounter,tConsSIPaymntRejCnter
                                    FROM       SIMasterTbl
                                    WHERE     SIID                = l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber
                                    --Debjyoti: HSBC PROD 14.7/HSSIS-32642 : 12-DEC-2023 Starts
                                    AND     LatestRule        <> 0
                                    --Debjyoti: HSBC PROD 14.7/HSSIS-32642 : 12-DEC-2023 Ends
                                    AND     Auth_Stat            = 'A';
                                    DBG('tautoterminationswew------>'||tSIPaymentRejectionCounter);
                                EXCEPTION
                                    WHEN OTHERS THEN
                                        DBG('tautoterminationswew------>'||tSIPaymentRejectionCounter);
                                        tSIPaymentRejectionCounter    := 0;
                                        tConsSIPaymntRejCnter        := 0;
                                        DBG('tautoterminationswewewe------>'||tSIPaymentRejectionCounter);
                                END;
                                DBG('tSIPaymentRejectionCounter------>sss'||tSIPaymentRejectionCounter);
                                DBG('tSIAutoTerminationCounter------>sssss'||tSIAutoTerminationCounter);
                                IF tConsSIPaymntRejCnter IS NOT NULL AND (tConsSIPaymntRejCnter>=tConsSIAutoCounter) THEN
                                    DBG('Calling spcancelsi');
                                    tSIDesc := 'Cancelled due to exceeding consecutive payment rejections';
                                    spCancelSI(l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber,
                                                tSIDesc,
                                                ipAppDate,
                                                ipMakerID,
                                                tResult);
                                    IF NOT tResult THEN
                                        DBG('Error spcancelsi');
                                        spInsertResultTbl('E-SIMASTUPD','SIMasterTbl',SUBSTR(SQLERRM, 1,250),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                                        RETURN;
                                    END IF;
                               ELSIF tSIAutoTerminationCounter IS NOT NULL AND (tSIPaymentRejectionCounter >= tSIAutoTerminationCounter) THEN
                                    DBG('Calling spcancelsi');
                                    tSIDesc := 'Cancelled due to exceeding Cumulative payment rejections';
                                    spCancelSI(l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber,
                                                tSIDesc,
                                                ipAppDate,
                                                ipMakerID,
                                                tResult);
                                    IF NOT tResult THEN
                                        DBG('Error spcancelsi');
                                        spInsertResultTbl('E-SIMASTUPD','SIMasterTbl',SUBSTR(SQLERRM, 1,250),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                                        RETURN;
                                    END IF;
                                END IF;
                            EXCEPTION
                                WHEN OTHERS THEN
                                    spInsertResultTbl('E-UPDATE','ConsolidatedTxnTbl','Transaction Not Settled','SpAgyUpdClg_h_Custom', ipKeyString,20051);
                            END;
                        END IF;
                    ELSE
                        DBG('Transaction Not Settled');
                        UPDATE ClearingTbl
                        SET     ClearingDate                = NULL
                                ,ClearerID                  = NULL
                                ,ClearerDate                = NULL
                                ,Mod_No                     = 1
                                ,ClearingStatus             = NULL
                                ,Auth_Stat                  = NULL
                                ,Remarks                    = ipRemarks
                                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                                --Kiran Start For HSBC-SGP Migration on 04/08/2008 >>
                                --,Reversalcode                 = pkgReversalCode
                                --Kiran End    For HSBC-SGP Migration on 04/08/2008 <<
                                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                        WHERE   TransactionNumber           = ipTransactionNumber;
                        DBG('NUMBER of Rows updated in ClearingTbl '||SQL%Rowcount);

                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                        UPDATE    ClearingTbl_Custom
                        SET        Reversalcode         = pkgReversalCode
                        WHERE     TransactionNumber    = ipTransactionNumber;
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End

                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1411 :: Javeed ::3-Aug-2016 Start
						--This update is not required , If clearing is at settlement level then individual intruments must be marked as settled but transaction clearin will happen based on current validations.

						/*
						Dbg('Updating txnsettlementtbl');
                        dbg('ipTransactionNumber :'||ipTransactionNumber);
                        UPDATE  TxnSettlementTbl
                        SET     LastModifiedUser            = NULL,
                                LastModifiedDate            = NULL,
                                Mod_No                      = ipCountUpdateSerial + 1,
                                ClearingStatus              = NULL,
                                PaidDate                    = NULL,
                                SettlementStatus            = 'N',
                                CheckStatus                 = NULL
                        WHERE   TransactionNumber           = ipTransactionNumber;
                        DBG('NUMBER of Rows updated in Txnsettlementtbl '||SQL%Rowcount);
						*/
						--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1411 :: Javeed ::3-Aug-2016 End
                    END IF;

                    IF  tSpresultTblRec.ErrorCode <> 'I-SUCCESS' THEN
                        DBG('ErrorDesc ' || tSpresultTblRec.Description);
                        spInsertResultTbl('E-UPDATE','ConsolidatedTxnTbl','Transaction Not Settled','SpAgyUpdClg_h_Custom', ipKeyString,20051);
                    END IF;

                ELSIF ipAuthStatus = 'R'  THEN
                    DBG('here in case of rejection while authorising...' );
                    DBG('UPDATE ClearingTbl...' );

                    UPDATE     ClearingTbl
                    SET        ClearerId                = NULL,
                            Clearerdate                = NULL,
                            AuthorizerID             = NULL,
                            AuthorizerDate             = NULL,
                            Mod_No                    =  1,
                            ClearingStatus             = NULL,
                            Auth_Stat                 = NULL,
                            Remarks                 = ipRemarks
                    WHERE     TransactionNumber         = ipTransactionNumber;
                    DBG('Clearingtbl is updated here....');

                    IF ipClearingLevel = 'S' THEN
                        DBG('ipClearingLevel here: '||ipClearingLevel);
                        DBG('ipTransactionNumber here: '||ipTransactionNumber);
                        DBG('ipSysReferenceNumber here: '||ipSysReferenceNumber);
                        DBG('UPDATE TxnSettlementTbl...' );

                        UPDATE  TxnSettlementTbl
                        SET     LastModifiedUser            = ipMakerID
                                ,LastModifiedDate           = ipAppDate
                                ,Mod_No                     = Mod_No+1 --ipCountUpdateSerial + 1, --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1411 :: Javeed ::3-Aug-2016
                                ,ClearingStatus             = NULL
                                ,PaidDate                   = NULL
                                ,SettlementStatus           = 'N'
                                ,Paid                       = 0
                                ,CheckStatus                = 'N'
                        WHERE   TransactionNumber           = ipTransactionNumber
                        And     SysReferenceNumber          = ipSysReferenceNumber
                        And     Auth_Stat                    = 'A';
                        DBG('TxnSettlementTbl Updated...' );
                    END IF;
                    tMode := 1;
                END IF;
            ELSIF tMode = 3 THEN
				-- TAO J2EE :: Khushi :: FAT_Issue#6 :: 10-May-2024 :: Starts
				BEGIN
					SELECT
						amcid
					INTO tkycamcid
					FROM
						funddemographicstbl
					WHERE
							fundid = l_utdtxn01.v_consolidatedtxntbl.fundid
						AND latestrule <> 0;
				EXCEPTION
					WHEN no_data_found THEN
						dbg('AMCID not found for fund: ' || l_utdtxn01.v_consolidatedtxntbl.fundid);
					WHEN others THEN
						dbg('In when others for fund: ' || l_utdtxn01.v_consolidatedtxntbl.fundid);    
				END;
				-- TAO J2EE :: Khushi :: FAT_Issue#6 :: 10-May-2024 :: Ends
				-- TAO J2EE :: Khushi :: GDTA-12013(Rollback GDTA-9264) :: 17-Feb-2025 :: Starts
				--Sathiss::GDTA-9264::07-Oct-2024::Start
				--tUHKYCReceived is getting filled once again by below code (after this)
				--if no data then tUHKYCReceived should be assigned to 0 as KycTrackingDetTbl_Custom
				--maintenance is not mandatory for always and tKYCTXN is enabled then this maintenance no more use
				--/*
				BEGIN
				--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::Start
                --   SELECT     NVL(AllKYCReceived, 0)
                --    INTO     tUHKYCReceived
                --    FROM     UnitHolderDetailTbl
                --    WHERE     UnitholderID    = l_utdtxn01.v_consolidatedtxntbl.UnitholderID;
                    --AND    Auth_Stat         = 'A';
                    SELECT   distinct NVL(AllKYCReceived, 0)
                    INTO     tUHKYCReceived
                    FROM     KycTrackingDetTbl_Custom
                    WHERE     EntityID    = l_utdtxn01.v_consolidatedtxntbl.UnitholderID
                    AND       EntityType = 'U'
                    AND       AmcID = tKYCAmcId;
                    --AND        ROWNUM             = 1;
                EXCEPTION
                    WHEN No_Data_Found THEN
                        --ROLLBACK;--fcis 9.2 itr SFR#11816726
                        --spInsertResultTbl('E-NOTFOUND','UnitHolderDetailTbl','UH Details are Not Found','SpAgyUpdClg_h_Custom', ipKeyString,20051);
                           spInsertResultTbl('E-NOTFOUND','KycTrackingDetTbl_Custom','UH Details are Not Found','SpAgyUpdClg_h_Custom', ipKeyString,20051);
				--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::End
                        RETURN;
                END;
				--*/
				--Sathiss::GDTA-9264::07-Oct-2024::End
				-- TAO J2EE :: Khushi :: GDTA-12013(Rollback GDTA-9264) :: 17-Feb-2025 :: Ends
		--Sriram@UAT/1413 Changes 15-APR-21 Starts
		--As part of BSTA-9025 and BSTA-7551 for updating the SettlementDueDate to PaidDate based on New client ctry AMC - UPDPAIDDTOSETDT and MOP - AutoClearingProcess
		BEGIN			
			SELECT NVL(K1.AutoClearingProcess,0)
				INTO tAutoClearingProcess
				FROM B_ModeOfPaymentTbl K1
				WHERE K1.PaymentMode = l_utdtxn01.v_consolidatedtxntbl.PaymentMode
				AND K1.SubPaymentMode = l_utdtxn01.v_consolidatedtxntbl.SubPaymentMode;
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				tAutoClearingProcess := 0;
				DBG('In NO_DATA_FOUND EXCEPTION. Failed to get data from B_ModeOfPaymentTbl');						
			WHEN OTHERS THEN
				tAutoClearingProcess := 0;
				DBG('In OTHERS EXCEPTION. Failed to get data from B_ModeOfPaymentTbl');
		END;
		pkgCustomUtils_Custom.spCmnCheckClientCtryAMC('UPDPAIDDTOSETDT', l_utdtxn01.v_consolidatedtxntbl.SourceEntityID, tUPDPAIDDTOSETDT);
		DBG('tAutoClearingProcess-->'||tAutoClearingProcess);
		DBG('tUPDPAIDDTOSETDT-->'||tUPDPAIDDTOSETDT);
		--Sriram@UAT/1413 Changes 15-APR-21 Ends
                BEGIN
                    DBG('Before Updating TxnSettlementTbl');
                    IF ipClearingStatus = 'CRU' THEN
                        UPDATE  TxnSettlementTbl
                        SET     LastModifiedUser            = 'SYSTEM'
                                ,LastModifiedDate           = ipAppDate
                                ,Mod_No                      = ipCountUpdateSerial + 1
                                ,ClearingStatus             = ipClearingStatus
                                ,PaidDate                   = Trunc(ipClearingDate)
                                ,SettlementStatus           = 'R'
                                ,Paid                       = 0
                                ,CheckStatus                = 'R'
                        WHERE   TransactionNumber           = ipTransactionNumber
                        AND     Auth_Stat                   = 'A';
                    ELSE
                        UPDATE  TxnSettlementTbl
                        SET     LastModifiedUser            = 'SYSTEM',
                                LastModifiedDate            = ipAppDate,
                                Mod_No                      = ipCountUpdateSerial + 1,
                                ClearingStatus              = ipClearingStatus,
				--FCIS_14.4.0.0.0$HSBCHK_Sprint_19::Chandrakanth B::BSTA-7551::03-Mar-2021::Start
                                --PaidDate                    = Trunc(ipClearingDate),
				--Sriram@UAT/1413 Changes 15-APR-21 Starts
				--PaidDate        			= Case When tPaidDateSameAsSettlementDate != 'N' Then SettlementDueDate Else Trunc(ipClearingDate) End,
				PaidDate        			= Case When tPaidDateSameAsSettlementDate != 'N' AND tUPDPAIDDTOSETDT <> 0 AND tAutoClearingProcess <> 0 Then SettlementDueDate Else Trunc(ipClearingDate) End,
				--Sriram@UAT/1413 Changes 15-APR-21 Ends
				--FCIS_14.4.0.0.0$HSBCHK_Sprint_19::Chandrakanth B::BSTA-7551::03-Mar-2021::End
                                SettlementStatus            = 'S'
                                ,CheckStatus                 = DECODE(ipClearingStatus,'CLG','C',ipCheckStatus)
                        WHERE   TransactionNumber           = ipTransactionNumber
                        AND     Auth_Stat                   = 'A'
                        AND     PaymentStatus               <> 'I'
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                        --binoy hsbc temp
                        --AND     PaidDate                  IS NULL
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                        AND     SubPaymentMode              IS NOT NULL
                        AND     PaymentMode                 IS NOT NULL
                        AND     NVL(SettlementStatus,'N')   = 'N';
                    END IF;

                    DBG('NUMBER of Rows Updated in TxnSettlementTbl '||SQL%Rowcount);
                EXCEPTION
                    WHEN OTHERS THEN
                        --ROLLBACK;--fcis 9.2 itr SFR#11816726
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                        --hsbc fix 1299
                        ROLLBACK to TxnClg;
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                        DBG('TxnSettlementTbl in OTHERS');
                        spInsertResultTbl('E-UPDATE','TxnSettlementTbl',SUBSTR(SQLERRM, 1,80),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                        RETURN;
                END;

                --In case if Transaction is rejected THEN irrespective of Payment Settlement the whole transaction will
                --be Rejected
                DBG('ipTransactionNumber = '||ipTransactionNumber);
                tSpResultTblRec.ErrorCode   := 'I-SUCCESS';
                tSpResultTblRec.ErrorNumber := 20056;
                tSpResultTblRec.Description := 'Activity Completed Successfully';
                IF NOT blnSettleTxn AND NVL(ipClearingStatus,'CLG') <> 'CRU' THEN
                    IF pkgSettlementProcess.sfCheckSettlementStatus(    ipTransactionNumber,
                                                                    tSpResultTblRec.ErrorCode,
                                                                    tSpResultTblRec.ErrorNumber,
                                                                    tSpResultTblRec.Description,
                                                                    tSpResultTblRec.ProcedureName
                                                                    ,ipModuleID
                                                                    )
                    THEN
                        blnSettleTxn    := TRUE;
                        DBG('blnSettleTxn is SET to TRUE');
                    ELSE
                        blnSettleTxn    := False;
                        DBG('blnSettleTxn is SET to false');

                    END IF;
                    DBG('tSpResultTblRec.ErrorCode    = '||tSpResultTblRec.ErrorCode);
                    DBG('tSpResultTblRec.Description  = '||tSpResultTblRec.Description);
                    opSettled   := blnSettleTxn;
                ELSE
                    opSettled   := blnSettleTxn;
                END IF;

                -- Abhishek  for updating Cumulative  Consecutive Rejection Counter Starts FCIS 9.1 ITR1 SFR#144
                IF  ipClearingStatus = 'CRU' AND l_utdtxn01.v_consolidatedtxntbl.RefType = '41' THEN
                    UPDATE     SIMasterTbl
                    SET     SIPaymentRejectionCounter     = NVL(SIPaymentRejectionCounter,0) + 1,
                            ConsSIPaymntRejCnter        = NVL(ConsSIPaymntRejCnter,0)+1
                    WHERE     SIID                        = l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber
                    AND        Auth_Stat                    = 'A';
                    spCmnCheckClientCtry ('SIRULEATFREQ',tRuleAtFreq,ipModuleID);
                    DBG('SIRULEATFREQ------>'||tRuleAtFreq);
                    IF tRuleAtFreq <> 0 THEN
                        DBG('truleatfreq11------>'||tRuleAtFreq);
                        SELECT     SIAutoTerminationCounter,ConsSIAutoCounter
                        INTO     tSIAutoTerminationCounter,tConsSIAutoCounter
                        FROM     FundSIFreqDetailsTbl a,FundDemographicsTbl b
                        WHERE     a.FundID                = b.FundID
                        AND        a.FundID                = l_utdtxn01.v_consolidatedtxntbl.FundID
                        AND     a.TransactionType        = l_utdtxn01.v_consolidatedtxntbl.TransactionType
                        AND     b.Auth_Stat                = 'A'
                        AND     b.Record_Stat             = 'O'
                        AND     b.Once_Auth             = 'Y'
                        AND     a.RuleEffectiveDate        = b.RuleEffectiveDate
                        AND        b.LatestRule            <> 0;
                        DBG('check for Auto Counter 1------>'||tSIAutoTerminationCounter);
                    ELSE
                        DBG('check for Auto Counter 2------>'||tRuleAtFreq);
                        BEGIN
                            SELECT     SIAutoTerminationCounter,ConsSIAutoCounter
                            INTO    tSIAutoTerminationCounter,tConsSIAutoCounter
                            FROM     SIMasterTbl
                            WHERE     SIID         = l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber
                            AND     Auth_Stat    = 'A';
                        EXCEPTION
                            WHEN OTHERS THEN
                            DBG('WHEN OTHERS :SELECT SIAutoTermCntr');
                        END;
                        DBG('check for Auto Counter 3------>'||tSIAutoTerminationCounter);
                    END IF;

                    IF tSIAutoTerminationCounter IS NULL THEN
                       DBG('check for Auto Counter 4------>'||tRuleAtFreq);
                        SELECT     SIAutoTerminationCounter,ConsSIAutoCounter
                        INTO     tSIAutoTerminationCounter,tConsSIAutoCounter
                        FROM     FundInvestmentAccountSITbl a,FundDemographicsTbl b
                        WHERE     a.FundID            = b.FundID
                        AND        a.FundID            = l_utdtxn01.v_consolidatedtxntbl.FundID
                        AND        a.TransactionType    = l_utdtxn01.v_consolidatedtxntbl.TransactionType
                        AND     b.Auth_Stat            = 'A'
                        AND     b.Record_Stat         = 'O'
                        AND     b.Once_Auth         = 'Y'
                        AND     a.RuleEffectiveDate    = b.RuleEffectiveDate
                        AND     b.LatestRule        <> 0;
                        DBG('check for Auto Counter 5------>'||tSIAutoTerminationCounter);
                    END IF;

                    BEGIN
                        SELECT     SIPaymentRejectionCounter,ConsSIPaymntRejCnter
                        INTO     tSIPaymentRejectionCounter,tConsSIPaymntRejCnter
                        FROM       SIMasterTbl
                        WHERE     SIID        = l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber
                        AND     Auth_Stat    = 'A';
                        DBG('check for Auto Counter 6------>'||tSIPaymentRejectionCounter);
                    EXCEPTION
                        WHEN OTHERS THEN
                            DBG('check for Auto Counter 7------>'||tSIPaymentRejectionCounter);
                            tSIPaymentRejectionCounter:=0;
                            DBG('check for Auto Counter 8------>'||tSIPaymentRejectionCounter);
                    END;
                    DBG('check for Auto Counter 9------>sss'||tSIPaymentRejectionCounter);
                    DBG('check for Auto Counter 10------>sssss'||tSIAutoTerminationCounter);

                    IF tConsSIPaymntRejCnter IS NOT NULL AND (tConsSIPaymntRejCnter>=tConsSIAutoCounter) THEN
                        DBG('Calling spcancelsi');
                        tSIDesc := 'Cancelled due to exceeding consecutive payment rejections';
                        spCancelSI(l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber,
                                    tSIDesc,
                                    ipAppDate,
                                    ipMakerID,
                                    tResult);
                        IF NOT tResult THEN
                            DBG('Error spcancelsi');
                            spInsertResultTbl('E-SIMASTUPD','SIMasterTbl',SUBSTR(SQLERRM, 1,250),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                            RETURN;
                        END IF;
                    ELSIF tSIAutoTerminationCounter IS NOT NULL AND (tSIPaymentRejectionCounter >= tSIAutoTerminationCounter) THEN
                        DBG('Calling spcancelsi');
                        tSIDesc := 'Cancelled due to exceeding Cumulative payment rejections';
                        spCancelSI(l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber,
                                    tSIDesc,
                                    ipAppDate,
                                    ipMakerID,
                                    tResult);
                        IF NOT tResult THEN
                            DBG('Error spcancelsi');
                            spInsertResultTbl('E-SIMASTUPD','SIMasterTbl',SUBSTR(SQLERRM, 1,250),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                            RETURN;
                        END IF;
                    END IF;

                ELSIF   ipClearingStatus = 'CLG' AND l_utdtxn01.v_consolidatedtxntbl.RefType='41' THEN
                    UPDATE     SIMasterTbl
                    SET     ConsSIPaymntRejCnter     = 0
                    WHERE     SIID                    = l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber
                    AND     Auth_Stat                = 'A';
            END IF;
            -- Abhishek  for updating Cumulative and Consecutive Rejection Counter Ends FCIS 9.1 ITR1 SFR#144

            IF blnSettleTxn OR ipClearingStatus = 'CRU' THEN
				Dbg('Going to update clearing table second time or third time');
                UPDATE     ClearingTbl
                SET     AuthorizerID         = 'SYSTEM',
                        AuthorizerDate         = TO_DATE((TO_CHAR(ipAppDate,'mm-dd-yyyy') || TO_CHAR(sfGetLocalTime(Pkgglobal.ModuleID),'HH24:MI:SS')),'MM-DD-YYYYHH24:MI:SS'), --ipAppDate,
                        ClearingDate         = ipClearingDate,
                        ClearerID             = ipMakerID,
                        ClearerDate         = TO_DATE((TO_CHAR(ipAppDate,'mm-dd-yyyy') || TO_CHAR(sfGetLocalTime(Pkgglobal.ModuleID),'HH24:MI:SS')),'MM-DD-YYYYHH24:MI:SS'), --ipAppDate
                        Mod_No                 = ipCountUpdateSerial + 1,
                        ClearingStatus         = ipClearingStatus,
                        Auth_Stat             = 'A',
                        Remarks             = ipRemarks
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                        --Kiran Start Retro For HSBC-SGP Migration on 04/08/2008 >>
                        --Vasuki@AFS-UAT5.5/430 On 06/Sep/2004 Start
                        --,Reversalcode         = pkgReversalCode
                        --Vasuki@AFS-UAT5.5/430 On 06/Sep/2004 End
                        --Kiran End   Retro For HSBC-SGP Migration on 04/08/2008 <<
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                WHERE     TransactionNumber     = ipTransactionNumber;

                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                UPDATE    ClearingTbl_Custom
                SET        Reversalcode         = pkgReversalCode
                WHERE     TransactionNumber    = ipTransactionNumber;
                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End

                -- This is outside the below if since the below if considers only the alloted transactions
                UPDATE     ConsolidatedTxnTbl
                --SET     ClearingDate         = ipClearingDate,
                SET     ClearingDate         = Trunc(ipClearingDate)
                --Mod_No = Mod_No + 1	--Mod_No increment takes place in pkgtransaction.pagymodcmntxn for amendment of txn
                WHERE     TransactionNumber     = ipTransactionNumber;

                IF (ipClearingStatus = 'CLG' OR ipClearingStatus = 'CRU') And l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = 'Y' THEN
                    UPDATE     ConsolidatedTxnTbl
                    --SET     ProvisionalFlag     = DECODE(ipClearingStatus,'CLG','C','CRU','R',ProvisionalFlag),
                    SET     ProvisionalFlag     = DECODE(ipClearingStatus,'CLG','C','CRU','R',ProvisionalFlag)
                    --Mod_No = Mod_No + 1    --Mod_No increment takes place in pkgtransaction.pagymodcmntxn for amendment of txn
                    WHERE     TransactionNumber     = ipTransactionNumber;

                    IF ipClearingStatus = 'CLG' THEN
                        UPDATE UHBalLedgerTbl
                        SET Settled                 = 'Y'
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                        --Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) start
                            ,Settlementdate            =    (SELECT    max(Trunc(PaidDate))
                                                            FROM    TxnSettlementTbl
                                                            WHERE    TransactionNumber = ipTransactionNumber
                                                            AND     SettlementStatus    = 'S'
                                                            --AND     Auth_Stat            = 'A'
                                                        )
                            --Leela R on 24/Feb/2010 for Bermuda Phase2 enhancements(FC v IS6.5.0.0.HSBCHK.4.0) end
                            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                        WHERE     TransactionNumber     = ipTransactionNumber;
                    /*
					PKGUPDATESETTLEMENTFORACCRUAL.SPINSERTSETTLEMENTUPDATE(IPTRANSACTIONNUMBER,
                                                   L_UTDTXN01.V_CONSOLIDATEDTXNTBL.DATEALLOTED,
                                                   TSETTLEMENTDATE,
                                                   IPAPPDATE,
                                                   STRERRORCODE,
                                                   STRERRORMSG);
					*/
                    END IF;--ipClearingStatus
                END IF;

                --If the subscription is cleared (all other existing checks over)
                IF ipClearingStatus = 'CLG' THEN
                    DBG('l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = '||l_utdtxn01.v_consolidatedtxntbl.AllotedFlag);
                    DBG('l_utdtxn01.v_consolidatedtxntbl.KYCReceived = '||l_utdtxn01.v_consolidatedtxntbl.KYCReceived);
                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                    --Vazeem@HSBC FCIS6.3/275 Start
                    --IF l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = 'Y' AND l_utdtxn01.v_consolidatedtxntbl.KYCReceived=1 THEN
          --FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::Start
					--SELECT    NVL(AllKYCReceived,0)
                    --INTO     tUHKYCReceived
                    --FROM       UnitHolderDetailTbl
                    --WHERE      UnitholderID    = l_utdtxn01.v_consolidatedtxntbl.UnitholderID
                    --AND        ROWNUM             = 1;
                 --FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::Start
                  BEGIN
                 --FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::End
                    SELECT   distinct NVL(AllKYCReceived,0)
                    INTO     tUHKYCReceived
                    FROM       KycTrackingDetTbl_Custom
                    WHERE      EntityID    = l_utdtxn01.v_consolidatedtxntbl.UnitholderID
                    AND        EntityType = 'U'
                    AND        AmcID = tKYCAmcId;
                    --AND        ROWNUM             = 1;
                  --FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::Start
                  EXCEPTION
                        WHEN NO_DATA_FOUND THEN
                                tUHKYCReceived	 :=	0;
                        WHEN OTHERS THEN
                                tUHKYCReceived	 :=	0;
                  END;
                  --FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::End
          --FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::End
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                    DBG('tUHKYCReceived = '||tUHKYCReceived);
					--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Starts
					--IF l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = 'Y' AND l_utdtxn01.v_consolidatedtxntbl.KYCReceived=1 AND tUHKYCReceived = 1THEN
					--Vazeem@HSBC FCIS6.3/275 End
					IF l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = 'Y' AND ((l_utdtxn01.v_consolidatedtxntbl.KYCReceived=1 AND tUHKYCReceived = 1)
					OR (tKYCTXN <> 0))THEN
					--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Ends			
                        UPDATE  ConsolidatedTxnTbl
                        SET     TxnCompleted        = 'Y',
                                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                                --Maruthi@HSBC FCIS 6.5 \1558 --Starts 22-apr-08
                                --CompletionDate    = ipClearingDate
                                CompletionDate        = ipAppDate
                                --Maruthi@HSBC FCIS 6.5 \1558 --Ends 22-apr-08
                                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                        WHERE   TransactionNumber   = ipTransactionNumber;
                        DBG('NUMBER of Rows Updated in ConsolidatedTxnTbl '||SQL%Rowcount);
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                        --Vazeem@fHSBC FCIS6.3 UAT/332 Start (This auto confirmation is not required)
                        --If the above is TRUE THEN loop through all linked redemptions
                        /*FOR EACHTXN IN c_TxnInfo(ipTransactionNumber)
                        LOOP

                            spFmgConfirmRedemption(NULL,NULL,NULL,ipAppDate,ipMakerid,1,ipKeyString,ipModuleID,EACHTXN.TransactionNumber,'N');

                            SELECT ErrorCode,Description,ErrorNumber
                            INTO tSpresultTblRec.ErrorCode,tSpresultTblRec.Description,tSpresultTblRec.ErrorNumber
                            FROM spResultTbl
                            WHERE KeyString = ipKeystring;
                            IF  tSpresultTblRec.ErrorCode <> 'I-SUCCESS' THEN
                                DBG('ErrorDesc ' || tSpresultTblRec.Description);
                                --ROLLBACK;--fcis 9.2 itr SFR#11816726
                                spInsertResultTbl('E-UPDATE','ConsolidatedTxnTbl',SUBSTR(SQLERRM, 1,250),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                                RETURN;
                            END IF;
                        END LOOP;*/
                        --KYC received is TRUE and transaction is alloted THEN UPDATE ConsolidatedTxnTbl SET TxnCompleted='Y'
                        --Vazeem@HSBC FCIS6.3 UAT/332 End
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                    END IF;
                END IF;
            ELSE
                DBG('Transaction Not Settled');
                UPDATE ClearingTbl
                SET     ClearingDate        = NULL,
                        ClearerID           = NULL,
                        ClearerDate         = NULL,
                        Mod_No              = ipCountUpdateSerial + 1,
                        ClearingStatus      = NULL,
                        Auth_Stat           = NULL,
                        Remarks             = ipRemarks
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                        --Kiran Start For HSBC-SGP Migration on 04/08/2008 >>
                        --,Reversalcode         = pkgReversalCode
                        --Kiran End    For HSBC-SGP Migration on 04/08/2008 <<
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                WHERE   TransactionNumber   = ipTransactionNumber;
                DBG('NUMBER of Rows updated in ClearingTbl '||SQL%Rowcount);

                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                UPDATE    ClearingTbl_Custom
                SET        Reversalcode         = pkgReversalCode
                WHERE     TransactionNumber    = ipTransactionNumber;
                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End

            END IF;
        END IF;
        DBG('ClearingTbl is Updated');

        EXCEPTION
            WHEN OTHERS THEN
                DBG('ClearingTBL is' || sqlErrm);
                --ROLLBACK;--fcis 9.2 itr SFR#11816726
                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                --hsbc fix 1299
                ROLLBACK to TxnClg;
                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                spInsertResultTbl('E-UPDATE','ClearingTbl2',SUBSTR(SQLERRM, 1,80),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                RETURN;
        END;
        /* If cheque is rejected and the parent txn is already alloted THEN
        ** insert an amendment record in txn table with amount = 0; */

        IF ipClearingStatus = 'CRU' AND l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = 'Y' AND (tMode = 2 OR tMode =3)  THEN
			Dbg('Transaction reversal???????');
            /** In case of chq on par with cash, alloc. would have been done.
            By mistake, the user makes the chq as CLG and saves. Now he
            realises the mistake and makes it as CRU. To take care of this
            situation the following code is written. The updating of the
            unit balance will be done by the allocation guy which
            will be called after this to allocate the new amended
            transaction **/
            /*** SAI 23-Sep-1996
            If there are 2 Txns - both ChqAllocOnParWithCash and both alloted, with units
            For example say T1-20000 and T2-40000 .Here the provisional units will be 60000;
            Consider that T1 was updated with CLG. This updates The unitbalance to UnitBalance +
            20000 and Provisionalunits to 40000. Now if T1 were to be rejected again, it will still
            enter the loop and try to reduce the provisional units, which is wrong. This is
            a limitation.;
            SAI 23-Sep-1996***/

            BEGIN
                UPDATE     ConsolidatedTxnTbl
                SET     OldTransactionNumber     = TransactionNumber,
                        OldReferenceNumber         = ReferenceNumber,
                        Mod_No                     = ipCountUpdateSerial + 1
                WHERE     TransactionNumber         = ipTransactionNumber;
            EXCEPTION
                WHEN OTHERS THEN
                    --ROLLBACK;--fcis 9.2 itr SFR#11816726
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                    --hsbc fix 1299
                    ROLLBACK to TxnClg;
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                    DBG('ConsolidatedTxnTbl CRU in OTHERS');
                    spInsertResultTbl('E-UPDATE','ConsolidatedTxnTbl',SUBSTR(SQLERRM, 1,80),'SpAgyUpdClg_h_Custom', ipKeyString,20051);
                    RETURN;
            END;

            -- The user rejects the cheque and does not do an amendment and hence
            -- the status should reflect that. Otherwise, there is no need for an user entered
            -- field. Moreover, this helps in correcting the sub. alloc. amendment in a big way.
            BEGIN
                SELECT     *
                INTO     tClearingTblRec
                FROM     ClearingTbl
                WHERE     TransactionNumber    = ipTransactionNumber;
            EXCEPTION
                WHEN OTHERS THEN
                    --ROLLBACK;--fcis 9.2 itr SFR#11816726
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                    --hsbc fix 1299
                    ROLLBACK to TxnClg;
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                    spInsertResultTbl('E-INSERT','ClearingTbl','','SpAgyUpdClg_h_Custom', ipKeyString,20015);
                    RETURN;
            END;

            tUnitsAlloted                                                 := l_utdtxn01.v_consolidatedtxntbl.UnitsAlloted;
            l_utdtxn01.v_consolidatedtxntbl.AcknowledgementPrinted        := 0;
            l_utdtxn01.v_consolidatedtxntbl.ConfirmationPrinted            := 0;
            l_utdtxn01.v_consolidatedtxntbl.Mod_No                        := 0;
            l_utdtxn01.v_consolidatedtxntbl.SentToRegistrar                := 0;
            l_utdtxn01.v_consolidatedtxntbl.TransactionCurrencyAmount    := 0;
            l_utdtxn01.v_consolidatedtxntbl.AmountApplied                := 0;
            l_utdtxn01.v_consolidatedtxntbl.UnitsApplied                := 0;
            l_utdtxn01.v_consolidatedtxntbl.PercentApplied                := 0;
            l_utdtxn01.v_consolidatedtxntbl.DateAlloted                    := NULL;
            l_utdtxn01.v_consolidatedtxntbl.UnitsAlloted                := NULL;
            l_utdtxn01.v_consolidatedtxntbl.UnitsConfirmed                := NULL;
            l_utdtxn01.v_consolidatedtxntbl.UnitsRejected                := NULL;
            l_utdtxn01.v_consolidatedtxntbl.AmountRejected                := NULL;
            l_utdtxn01.v_consolidatedtxntbl.OldTransactionNumber        := l_utdtxn01.v_consolidatedtxntbl.TransactionNumber;
            l_utdtxn01.v_consolidatedtxntbl.OldReferenceNumber            := l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber;
            l_utdtxn01.v_consolidatedtxntbl.ProvisionalFlag                := NULL;
            l_utdtxn01.v_consolidatedtxntbl.GrossAmtInFbccy             := NULL;
            l_utdtxn01.v_consolidatedtxntbl.NetAmtInFbccy                 := NULL;
            l_utdtxn01.v_consolidatedtxntbl.SettlementAmtInTxnCcy         := NULL;
            l_utdtxn01.v_consolidatedtxntbl.GrossOrNet                    := 'G';
            l_utdtxn01.v_consolidatedtxntbl.TransactionMode             := 'A';
            --9NT1588 - Legacy Issue - SFR#14 - BEGIN    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016
            l_utdtxn01.v_consolidatedtxntbl.TransactionNumber             := NULL;
            l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber             := NULL;
            --9NT1588 - Legacy Issue - SFR#14 - End
            DBG(' Reference No '||l_utdtxn01.v_consolidatedtxntbl.ReferenceNumber);
            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
            --Note:: tConsolidatedTxnTblRec replace by l_utdtxn01.v_consolidatedtxntbl
            --Kiran Start Retro For HSBC-SGP Migration on 04/08/2008 >>
            --Vasuki@AFS-UAT5.5/580 On 05/Nov/2004 Start
            l_utdtxn01.v_consolidatedtxntbl.Maker_ID                               := ipMakerID;
            l_utdtxn01.v_consolidatedtxntbl.Maker_Dt_Stamp                        := ipMakerDate;
            l_utdtxn01.v_consolidatedtxntbl.Checker_ID                             := 'SYSTEM';
            l_utdtxn01.v_consolidatedtxntbl.Checker_Dt_Stamp                    := ipMakerDate;
            --Vasuki@AFS-UAT5.5/580 On 05/Nov/2004 End
            --Kiran End   Retro For HSBC-SGP Migration on 04/08/2008 <<
            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
            tClearingTblRec.ClearingStatus                                := 'CLG';
            tClearingTblRec.Mod_No                                        := 0;

            BEGIN
                IF l_utdtxn01.v_txnintermediarytbl.COUNT > 0 THEN
                    l_utdtxn01.v_txnintermediarytbl.DELETE;
                END IF;

                FOR EachRow IN (SELECT * FROM TxnIntermediaryTbl WHERE TransactionNumber = ipTransactionNumber) LOOP
                    l_utdtxn01.v_txnintermediarytbl(tBrokerCount)     := EachRow;
                    tBrokerCount                                     := tBrokerCount + 1;
                END LOOP;

            EXCEPTION
                WHEN No_Data_Found THEN
				--FCIS_12.4.0.0.0$HSBCHK_R17 - Malar :: Sonar fix:: 4-Aug-2020 :: Start
				-- NULL;
				dbg('Going to No Data Found Exception');
				--FCIS_12.4.0.0.0$HSBCHK_R17 - Malar :: Sonar fix:: 4-Aug-2020 :: End
                WHEN OTHERS THEN
                    --ROLLBACK;--fcis 9.2 itr SFR#11816726
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                    --hsbc fix 1299
                    ROLLBACK to TxnClg;
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                    spInsertResultTbl('E-INSERT','TxnIntermediaryTbl','','SpAgyUpdClg_h_Custom', ipKeyString,20015);
                    RETURN;
            END;

            BEGIN
                SELECT --+ALL_ROWS
                        *
                INTO     l_utdtxn01.v_transactioncerttbl
                FROM     TransactionCertTbl
                WHERE     TransactionNumber     = ipTransactionNumber;
                DBG('SQL%ROWCOUNT - ' ||SQL%ROWCOUNT);
            EXCEPTION
                WHEN No_Data_Found THEN
                  --FCIS_12.4.0.0.0$HSBCHK_R17 - Malar :: Sonar fix:: 4-Aug-2020 :: Start
				-- NULL;
				dbg('Going to No Data Found Exception');
				--FCIS_12.4.0.0.0$HSBCHK_R17 - Malar :: Sonar fix:: 4-Aug-2020 :: End
                WHEN OTHERS THEN
                    --ROLLBACK;--fcis 9.2 itr SFR#11816726
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                    --hsbc fix 1299
                    ROLLBACK to TxnClg;
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                    spInsertResultTbl('E-INSERT','TransactionCertTbl','','SpAgyUpdClg_h_Custom', ipKeyString,20015);
                    RETURN;
            END;

            BEGIN
                SELECT --+ALL_ROWS
                        *
                INTO     l_utdtxn01.v_txndeliverytbl
                FROM     TxnDeliveryTbl
                WHERE     TransactionNumber     = ipTransactionNumber;
                DBG('SQL%ROWCOUNT - ' ||SQL%ROWCOUNT);
            EXCEPTION
                WHEN No_Data_Found THEN
                    	 --FCIS_12.4.0.0.0$HSBCHK_R17 - Malar :: Sonar fix:: 4-Aug-2020 :: Start
						-- NULL;
						dbg('Going to No Data Found Exception');
						--FCIS_12.4.0.0.0$HSBCHK_R17 - Malar :: Sonar fix:: 4-Aug-2020 :: End
                WHEN OTHERS THEN
                    --ROLLBACK;--fcis 9.2 itr SFR#11816726
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                    --hsbc fix 1299
                    ROLLBACK to TxnClg;
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                    spInsertResultTbl('E-INSERT','TransactionCertTbl','','SpAgyUpdClg_h_Custom', ipKeyString,20015);
                    RETURN;
            END;

            DBG('Before calling pkgSettlementProcess.sfInitializePlsqlStructures');
            DBG('After calling pkgSettlementProcess.sfInitializePlsqlStructures');
            FOR EachTxnSettlementRec IN c_TxnSettlementTbl(ipTransactionNumber) LOOP
                tCount  := l_utdtxn01.v_txnsettlementtbl.COUNT;
                l_utdtxn01.v_txnsettlementtbl(tCount).TransactionNumber                        := NULL;
                l_utdtxn01.v_txnsettlementtbl(tCount).Productid                              := EachTxnSettlementRec.Productid;
                l_utdtxn01.v_txnsettlementtbl(tCount).Policynumber                           := EachTxnSettlementRec.Policynumber;
                l_utdtxn01.v_txnsettlementtbl(tCount).Sysreferencenumber                     := NULL;
                l_utdtxn01.v_txnsettlementtbl(tCount).UnitholderID                           := EachTxnSettlementRec.UnitholderID;
                l_utdtxn01.v_txnsettlementtbl(tCount).Auth_Stat                              := NULL;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymentreferencenumber                := EachTxnSettlementRec.paymentreferencenumber;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymentmode                            := EachTxnSettlementRec.paymentmode;
                l_utdtxn01.v_txnsettlementtbl(tCount).subpaymentmode                         := EachTxnSettlementRec.subpaymentmode;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymentcurrency                        := EachTxnSettlementRec.paymentcurrency;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymentdate                            := EachTxnSettlementRec.paymentdate;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymentamount                          := 0;
                l_utdtxn01.v_txnsettlementtbl(tCount).bankcharges                            := EachTxnSettlementRec.bankcharges;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymentcharges                         := EachTxnSettlementRec.paymentcharges;
                l_utdtxn01.v_txnsettlementtbl(tCount).exchangeratesource                     := EachTxnSettlementRec.exchangeratesource;
                l_utdtxn01.v_txnsettlementtbl(tCount).exchangerate                           := EachTxnSettlementRec.exchangerate;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymentfbctxnamount                    := 0;
                l_utdtxn01.v_txnsettlementtbl(tCount).autosettlement                         := EachTxnSettlementRec.autosettlement;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymentstatus                          := EachTxnSettlementRec.paymentstatus;
                l_utdtxn01.v_txnsettlementtbl(tCount).settlementmethod                       := EachTxnSettlementRec.settlementmethod;
                l_utdtxn01.v_txnsettlementtbl(tCount).settlementduedate                      := EachTxnSettlementRec.settlementduedate;
                IF tClearingTblRec.ClearingStatus = 'CLG' THEN
                    l_utdtxn01.v_txnsettlementtbl(tCount).SettlementStatus                       := 'S';
                    l_utdtxn01.v_txnsettlementtbl(tCount).PaidDate                               := tClearingTblRec.ClearingDate;
                ELSIF tClearingTblRec.ClearingStatus = 'CRU' THEN
                    l_utdtxn01.v_txnsettlementtbl(tCount).SettlementStatus                       := 'R';
                ELSE
                    l_utdtxn01.v_txnsettlementtbl(tCount).SettlementStatus                       := 'N';
                    l_utdtxn01.v_txnsettlementtbl(tCount).PaidDate                               := NULL;
                END IF;

                l_utdtxn01.v_txnsettlementtbl(tCount).Paid                                  := 0;
                l_utdtxn01.v_txnsettlementtbl(tCount).PaymentAlternateAmount                 := 0;
                l_utdtxn01.v_txnsettlementtbl(tCount).EntityId                               := EachTxnSettlementRec.EntityId;
                l_utdtxn01.v_txnsettlementtbl(tCount).EntityType                             := EachTxnSettlementRec.EntityType;
                pkgSettlementProcess.gStatus_Type                                            := l_utdtxn01.v_txnsettlementtbl(tCount).SettlementStatus;
                l_utdtxn01.v_txnsettlementtbl(tCount).ClearingStatus                         := tClearingTblRec.ClearingStatus;
                pkgSettlementProcess.gPymtDtlsClicked_Type                                    := 1;
                l_utdtxn01.v_txnsettlementtbl(tCount).settlementat                           := EachTxnSettlementRec.settlementat;
                l_utdtxn01.v_txnsettlementtbl(tCount).Chequenumber                           := EachTxnSettlementRec.ChequeNumber;
                l_utdtxn01.v_txnsettlementtbl(tCount).Chequeamount                           := 0;
                l_utdtxn01.v_txnsettlementtbl(tCount).chequecurrency                         := EachTxnSettlementRec.PaymentCurrency;
                l_utdtxn01.v_txnsettlementtbl(tCount).chequedate                             := EachTxnSettlementRec.chequedate;
                l_utdtxn01.v_txnsettlementtbl(tCount).draweebankcode                         := EachTxnSettlementRec.draweebankcode;
                l_utdtxn01.v_txnsettlementtbl(tCount).draweebranchname                       := EachTxnSettlementRec.draweebranchname;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymentremarks                         := EachTxnSettlementRec.paymentremarks;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymenttype                            := EachTxnSettlementRec.paymenttype;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartyaddress                      := EachTxnSettlementRec.thirdpartyaddress;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartyaddressline1                 := EachTxnSettlementRec.thirdpartyaddressline1;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartyaddressline2                 := EachTxnSettlementRec.thirdpartyaddressline2;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartyaddressline3                 := EachTxnSettlementRec.thirdpartyaddressline3;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartyaddressline4                 := EachTxnSettlementRec.thirdpartyaddressline4;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartybiccode                      := EachTxnSettlementRec.thirdpartybiccode;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartycountrycode                  := EachTxnSettlementRec.thirdpartycountrycode;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartypaymentreference             := EachTxnSettlementRec.thirdpartypaymentreference;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartystate                        := EachTxnSettlementRec.thirdpartystate;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartyusstate                     := EachTxnSettlementRec.thirdpartyusstate;
                l_utdtxn01.v_txnsettlementtbl(tCount).thirdpartyzipcode                      := EachTxnSettlementRec.thirdpartyzipcode;
                l_utdtxn01.v_txnsettlementtbl(tCount).transferaccountcurrency                := EachTxnSettlementRec.transferaccountcurrency;
                l_utdtxn01.v_txnsettlementtbl(tCount).transferaccountholdername              := EachTxnSettlementRec.transferaccountholdername;
                l_utdtxn01.v_txnsettlementtbl(tCount).transferaccountnumber                  := EachTxnSettlementRec.transferaccountnumber;
                l_utdtxn01.v_txnsettlementtbl(tCount).transferaccounttype                    := EachTxnSettlementRec.transferaccounttype;
                l_utdtxn01.v_txnsettlementtbl(tCount).transferbranchcode                     := EachTxnSettlementRec.transferbranchcode;
                l_utdtxn01.v_txnsettlementtbl(tCount).transferreferencenumber                := EachTxnSettlementRec.transferreferencenumber;
                l_utdtxn01.v_txnsettlementtbl(tCount).creditcardrefno                        := EachTxnSettlementRec.creditcardrefno;
                l_utdtxn01.v_txnsettlementtbl(tCount).inkindpaymentdetails                   := EachTxnSettlementRec.inkindpaymentdetails;
                l_utdtxn01.v_txnsettlementtbl(tCount).paymentaddressdetails                  := EachTxnSettlementRec.paymentaddressdetails;
                l_utdtxn01.v_txnsettlementtbl(tCount).oldpaymentreferenceno                  := EachTxnSettlementRec.Sysreferencenumber;
                l_utdtxn01.v_txnsettlementtbl(tCount).Maker_ID                              := EachTxnSettlementRec.Maker_ID;
                l_utdtxn01.v_txnsettlementtbl(tCount).Maker_Dt_Stamp                        := EachTxnSettlementRec.Maker_Dt_Stamp;
                l_utdtxn01.v_txnsettlementtbl(tCount).Mod_No                                 := 0;
                l_utdtxn01.v_txnsettlementtbl(tCount).LastModifiedUser                       := NVL(EachTxnSettlementRec.LastModifiedUser,ipMakerID);
                l_utdtxn01.v_txnsettlementtbl(tCount).LastModifiedDate                       := NVL(EachTxnSettlementRec.LastModifiedDate,ipAppDate);
                l_utdtxn01.v_txnsettlementtbl(tCount).UHBICCode                              := EachTxnSettlementRec.UHBICCode;
                l_utdtxn01.v_txnsettlementtbl(tCount).SwiftFormat                            := EachTxnSettlementRec.SwiftFormat;
                l_utdtxn01.v_txnsettlementtbl(tCount).BankCharged                            := EachTxnSettlementRec.BankCharged;
                l_utdtxn01.v_txnsettlementtbl(tCount).Beneficiary                            := EachTxnSettlementRec.Beneficiary;
                l_utdtxn01.v_txnsettlementtbl(tCount).BeneficiaryAdd1                        := EachTxnSettlementRec.BeneficiaryAdd1;
                l_utdtxn01.v_txnsettlementtbl(tCount).BeneficiaryAdd2                        := EachTxnSettlementRec.BeneficiaryAdd2;
                l_utdtxn01.v_txnsettlementtbl(tCount).BeneficiaryAdd3                        := EachTxnSettlementRec.BeneficiaryAdd3;
                l_utdtxn01.v_txnsettlementtbl(tCount).BeneficiaryBICCode                     := EachTxnSettlementRec.BeneficiaryBICCode;
                l_utdtxn01.v_txnsettlementtbl(tCount).BeneficiaryAcctNo                      := EachTxnSettlementRec.BeneficiaryAcctNo;
                l_utdtxn01.v_txnsettlementtbl(tCount).BeneficiaryCode                        := EachTxnSettlementRec.BeneficiaryCode;
                l_utdtxn01.v_txnsettlementtbl(tCount).BeneficiaryInfo                        := EachTxnSettlementRec.BeneficiaryInfo;
                l_utdtxn01.v_txnsettlementtbl(tCount).Intermediary                           := EachTxnSettlementRec.Intermediary;
                l_utdtxn01.v_txnsettlementtbl(tCount).IntermediaryAdd1                       := EachTxnSettlementRec.IntermediaryAdd1;
                l_utdtxn01.v_txnsettlementtbl(tCount).IntermediaryAdd2                       := EachTxnSettlementRec.IntermediaryAdd2;
                l_utdtxn01.v_txnsettlementtbl(tCount).IntermediaryAdd3                       := EachTxnSettlementRec.IntermediaryAdd3;
                l_utdtxn01.v_txnsettlementtbl(tCount).IntermediaryBICCode                    := EachTxnSettlementRec.IntermediaryBICCode;
                l_utdtxn01.v_txnsettlementtbl(tCount).IntermediaryAcctNo                     := EachTxnSettlementRec.IntermediaryAcctNo;
                l_utdtxn01.v_txnsettlementtbl(tCount).IntermediaryCode                       := EachTxnSettlementRec.IntermediaryCode;
                l_utdtxn01.v_txnsettlementtbl(tCount).IntermediaryInfo                       := EachTxnSettlementRec.IntermediaryInfo;
                l_utdtxn01.v_txnsettlementtbl(tCount).FurtherCreditName                      := EachTxnSettlementRec.FurtherCreditName;
                l_utdtxn01.v_txnsettlementtbl(tCount).FurtherCreditAcctNo                    := EachTxnSettlementRec.FurtherCreditAcctNo;
                l_utdtxn01.v_txnsettlementtbl(tCount).Reference1                             := EachTxnSettlementRec.Reference1;
                l_utdtxn01.v_txnsettlementtbl(tCount).Reference2                             := EachTxnSettlementRec.Reference2;
                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                --Anil Start Retro For HSBC-SGP Migration on 04/08/2008 >>
                l_utdtxn01.v_txnsettlementtbl(tCount).Checkstatus                            := 'N';
                --Anil End Retro For HSBC-SGP Migration on 04/08/2008 <<
                --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                l_utdtxn01.v_txnsettlementtbl(tCount).IBAN                                   := EachTxnSettlementRec.IBAN;--Arvind FCIS8.4 16/02/09 IBAN Changes
                l_utdtxn01.v_txnsettlementtbl(tCount).IntermediaryIBAN                       := EachTxnSettlementRec.IntermediaryIBAN;
                l_utdtxn01.v_txnsettlementtbl(tCount).BeneficiaryIBAN                        := EachTxnSettlementRec.BeneficiaryIBAN;
                      l_utdtxn01.v_txnsettlementtbl(tCount).BeneficiaryID                    := NVL(EachTxnSettlementRec.BeneficiaryID,NULL);
                      l_utdtxn01.v_txnsettlementtbl(tCount).BeneficiaryPercentage           := NVL(EachTxnSettlementRec.BeneficiaryPercentage,NULL);
            END LOOP;
            DBG('Filled all the Settlement Information');
            DBG('Count of l_utdtxn01.v_txnsettlementtbl(tCount).TransactionNumber '||l_utdtxn01.v_txnsettlementtbl.COUNT);

            pkgTransactionBll.pkgTxnAddInfo.ScripBased              := NULL;
            IF NOT pkgtransaction.fn_gen_transaction
            (
                l_utdtxn01
                ,pkgError.ErrorCode
                ,pkgError.Description
            )
            THEN
                --RAISE SIGenInError;
                spInsertResultTbl(pkgError.ErrorCode,'Transaction Generation',pkgError.Description,'SpAgyUpdClg_h_Custom', ipKeyString,'21545');
                RETURN;
            END IF;

            --9NT1588 - Legacy Issue - SFR#14 - BEGIN
            blnresult                                                := pkgbulkauthorize.sfInsertTransactionData;
            IF NOT blnresult THEN
                spInsertResultTbl(pkgError.ErrorCode,'Transaction Generation',pkgError.Description,'SpAgyUpdClg_h_Custom', ipKeyString,'21545');
                RETURN;
            END IF;
            --9NT1588 - Legacy Issue - SFR#14 - BEGIN

            tTransactionNumber := l_utdtxn01.v_consolidatedtxntbl.TransactionNumber;

            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
            --Kiran Start Retro For HSBC-SGP Migration on 04/08/2008 >>
            --Vasuki@AFS-UAT5.5/430 On 06/Sep/2004 Start
            UPDATE     ConsolidatedTxnTbl
            SET     ReversalCode         = pkgReversalCode
            WHERE     TransactionNumber     = tTransactionNumber;

            UPDATE     Clearingtbl_Custom
            SET     ReversalCode         = pkgReversalCode
            WHERE     TransactionNumber     = tTransactionNumber;

            --Vasuki@AFS-UAT5.5/430 On 06/Sep/2004 End
            --Kiran End   Retro For HSBC-SGP Migration on 04/08/2008 <<
            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End

            /* INSERT A REC IN EscrowTbl */
            BEGIN
                INSERT INTO EscrowTbl
                (
                    TransactionNumber,
                    AllocationDate,
                    NumberOfUnits,
                    EffectiveDate
                )
                VALUES
                (
                    l_utdtxn01.v_consolidatedtxntbl.TransactionNumber,
                    Trunc(ipClearingDate),
                    -1 * tUnitsAlloted,
                    l_utdtxn01.v_consolidatedtxntbl.TransactionDate
                );
            DBG('After Insert INTO EscrowTbl.');
            EXCEPTION
                WHEN OTHERS THEN
                    --ROLLBACK;--fcis 9.2 itr SFR#11816726
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                    --hsbc fix 1299
                    ROLLBACK to TxnClg;
                    --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                    DBG('OTHERS EXCEPTION INTO EscrowTbl.');
                    spInsertResultTbl('E-INSERT','EscrowTbl',SUBSTR(SQLERRM, 1,80),'SpAgyUpdClg_h_Custom', ipKeyString,20015);
                    RETURN;
            END;

            /**** SCF # 16 STR 3 Start Madhubala ******
            a record should be found in TxnMaturityTbl for new Txn No. ***/
            UPDATE     TxnMaturityTbl
            SET     TransactionNumber     = tTransactionNumber
            WHERE     TransactionNumber     = ipTransactionNumber;

        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
        --Raman Starts Changes on 05-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
        --ELSIF ipClearingStatus = 'CLG' AND l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = 'Y' and (tMode = 2 or tMode = 3) And blnSettleTxn THEN
        ELSIF ipClearingStatus = 'CLG' AND l_utdtxn01.v_consolidatedtxntbl.AllotedFlag = 'Y' and (tMode = 2 or tMode = 3) AND NVL(l_utdtxn01.v_consolidatedtxntbl.TransactionSubType, '~') != 'M' THEN
        --Raman Ends Changes on 05-May-2006 - HSBC - FCIS6.3 #TxnSettlementTbl-PWT3.9
            DBG('Coming for UPDATE in UHFUDNTBL');
            IF blnSettleTxn THEN    --Vazeem@HSBC FCIS6.5 UAT/2120 4/9/2009
            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End    --as above is also correct and doing nothing in ELSE so can combine this with above including TxnSubType
                IF NVL(l_utdtxn01.v_consolidatedtxntbl.UnitTrackingIndicator,1) <> 0 THEN
                    FOR EachCurAging IN CurAging(l_utdtxn01.v_consolidatedtxntbl.TransactionNumber)
                    LOOP
                        UPDATE     UnitHolderFundTbl
                        SET     UnitBalance         = UnitBalance + EachCurAging.UnitsAlloted,
                                ProvisionalUnits     = NVL(ProvisionalUnits,0) - NVL(EachCurAging.UnitsAlloted,0)
                        WHERE     FundID                 = EachCurAging.FundID
                        And     UnitholderID         = EachCurAging.UnitholderID
                        And     ProductId             = EachCurAging.ProductId
                        And     PolicyNumber         = EachCurAging.PolicyNumber;

                PKGAGING.SPUPDUHFUNDBALANCETBL (EACHCURAGING.UNITSALLOTED,
                                                EACHCURAGING.FUNDID,
                                                EACHCURAGING.UNITHOLDERID,
                                                EACHCURAGING.PRODUCTID,
                                                EACHCURAGING.POLICYNUMBER,
                                                EACHCURAGING.UNITSCLASSIFICATION,
                                                STRERRORCODE);
                IF  NVL(STRERRORCODE,'XX') <> 'I-SUCCESS' THEN
                    SPINSERTRESULTTBL(STRERRORCODE,'sPUpdUHFundbalancetbl',STRERRORMSG,'spAgyUpdClg', IPKEYSTRING,NUMERRORNUMBER);
                    RETURN;
                END IF;

                    END LOOP;
                ELSE
                    UPDATE     UHFundDeliveryBalanceTbl
                    SET        UnitBalance         = UnitBalance + l_utdtxn01.v_consolidatedtxntbl.UnitsAlloted,
                            ProvisionalUnits     = ProvisionalUnits - l_utdtxn01.v_consolidatedtxntbl.UnitsAlloted
                    WHERE   UnitholderID         = l_utdtxn01.v_consolidatedtxntbl.UnitholderID
                    AND     FundID                 = l_utdtxn01.v_consolidatedtxntbl.FundID
                    AND     EntityID             = NVL(tDeliveryEntityID,EntityID)
                    AND     EntityType             = tDeliveryEntityType
                    AND     DeliveryOption     = l_utdtxn01.v_consolidatedtxntbl.DeliveryOption;
                END IF;

                IF NVL(l_utdtxn01.v_consolidatedtxntbl.CertReqd,'0') <> '0' THEN
                    -- Call the certificate procedure***********************************************
                    spCertProcessOnConf(ipTransactionNumber,strErrorCode,strErrorMsg,numErrorNumber);
                    IF NVL(strErrorCode,'XX') <> 'I-SUCCESS' THEN
                        --ROLLBACK;--fcis 9.2 itr SFR#11816726
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
                        --hsbc fix 1299
                        ROLLBACK to TxnClg;
                        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
                        spInsertResultTbl(strErrorCode,'spCertProcessOnConf',strErrorMsg,'SpAgyUpdClg_h_Custom', ipKeyString,numErrorNumber);
                        RETURN;
                    END IF;
                END IF;
            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
            --Vazeem@HSBC FCIS6.5 UAT/2120 4/9/2009 Start
            ELSE
                DBG('Not updated Since Txn is not settled');
            END IF;        --blnSettleTxn
            --Vazeem@HSBC FCIS6.5 UAT/2120 End
            --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
            /***Jacob 06/Feb/1999.
            Removed the code which updates the NoofUnitholders in the FundpriceHdrTbl
            for cleared Transactions already alloted. If
            the allocation for cheque/Transfer/credit card txns on par with cash is not updating
            the NoOfunitholders THEN its a problem with allocation and has to be fixed there
            ***/
        END IF;
    END IF;

    tCriteria:= 'TransactionNumber = '||''''||ipTransactionNumber||'''';

    IF ipCommit = TRUE THEN
        DBG('before committing');
        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start    --uncommenting the commented
        --COMMIT;
        COMMIT;
        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
    END IF;
    DBG('SUCCEFULLY SpAgyUpdClg_h_Custom is OUT' );
    spInsertResultTbl('I-SUCCESS','','Success',NVL(tTransactionNumber, ' '), ipKeyString,20056);
EXCEPTION
    WHEN OTHERS THEN
        --ROLLBACK;--fcis 9.2 itr SFR#11816726
        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: Start
        --hsbc fix 1299
        ROLLBACK to TxnClg;
        --FCIS_12.1.0.0.0$HSBCHK_R1 :: Settlement Processing :: Salonee :: 20-May-2016 :: End
        DBG('Others EXCEPTION SpAgyUpdClg_h_Custom is OUT' || SqlERRM);
        spInsertResultTbl('I-FAIL','',SUBSTR(SQLERRM, 1,80),'SpAgyUpdClg_h_Custom', ipKeyString,20054);
        RETURN;
END SpAgyUpdClg_h_Custom;
/