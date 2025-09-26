CREATE OR REPLACE PROCEDURE spAutoUpdtTxnComplete_h_Custom(ipKeyString    IN SPResultTbl.KeyString%TYPE,
														   ipAppDate      IN Sysparamtbl.DateToday%TYPE,
														   ipUserID       IN ConsolidatedTxnTbl.Maker_ID%TYPE,
														   ipModuleID     IN ConsolidatedTxnTbl.ModuleID%TYPE,
														   ipUnitHolderID IN ConsolidatedTxnTbl.UNITHOLDERID%TYPE,
														   ipFundID       IN ConsolidatedTxnTbl.FUNDID%TYPE) IS
	/***************************************************************************************************************************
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
    **  Copyright © 1995 - 2013 by
    **  Oracle Financial Services Software Limited.
    **
    **  Procedure Name      :   spAutoUpdateTxnCompletion
    **  File Name           :   spAutoUpdateTxnCompletion.sql
    **  Date of creation    :   August 30,2006
    **  Written by          :   Krishna Pathak
    **  Release             :   FCIS 6.4, OASIS Development
    **
    **  Purpose             :   This procedure is writen to auto complete the transaction as per KYC information at UH and Transaction level.
    **
    **  Logic               :
    **
    ***************************************************************************************************************************
    **  CHANGE LOG
    **  ---------------------
    **  Last Modified By      : Salonee Gandhi
    **  Last modified on      : 04-Feb-2013
    **  Reason                : HSBC CRF2680 and CRF2379 - IFS-ORA596: FCIS 6.5.0.0.0$HSBCHK_R29::IPS Payment Approval
    **
    **  Last Modified By     : Salonee Madan
    **  Last Modified On     : 03-Jun-2016
    **  Last Modified Reason : FCIS_12.1.0.0.0$HSBCHK_R1 - HSBC Migration
    **  Search String        : FCIS_12.1.0.0.0$HSBCHK_R1 :: Transaction Completion
	**
	**	Last Modified By      : Deepthi Kamal
    **  Last modified on      : 02-Aug-2021
    **  Reason                : GLOBALTA-4878 - KYC Tracking processing changes at UH level
    **********************************************************************************************/
	-----------------------------------------------------------------
	--Variable declaration
	-----------------------------------------------------------------

	tApplicationDate DATE;
	tRecCount        INTEGER := 0;
	tErrorCode       spresulttbl.ErrorCode%TYPE;
	tErrornumber     spresulttbl.Errornumber%TYPE;
	tErrorMsg        spresulttbl.Description%TYPE;		
    tUKTxnStatus     clientctrytbl.FUNCTIONAPPLICABLE%TYPE;	--FCIS_12.1.0.0.0$HSBCUK_S15 :: Transaction Completion :: Lalatendu puhan :: 15-May-2019
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Starts
	tKYCTXN	ClientCtrytbl.FunctionApplicable%Type; 
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree	:: Ends
	TYPE pkgCompletionTxnTempType IS TABLE OF COMPLETIONTXNTEMPTBL%ROWTYPE;
	pkgCompletionTxnTempData pkgCompletionTxnTempType;
	tHighDate					DATE;--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal
	--FCIS_14.5.0.0.0$HSBCMINT :: Sprint8.1 :: GLOBALTA-19112 GLOBALTA-18961:: Anjani:: 16-Nov-2022 :: Starts
	tRENUNCIATIONSKP						ClientCtrytbl.FunctionApplicable%Type; 
	--FCIS_14.5.0.0.0$HSBCMINT :: Sprint8.1 :: GLOBALTA-19112 GLOBALTA-18961:: Anjani:: 16-Nov-2022 :: Ends
	CURSOR cTxnForKYC(unitholderid_IN consolidatedtxntbl.unitholderid%TYPE, fundid_IN consolidatedtxntbl.fundid%TYPE) IS
	--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::Start
		--SELECT a.unitholderid, a.transactionnumber, a.fundid, a.kycreceived
		--  FROM consolidatedtxntbl a, unitholderdetailtbl b
		-- WHERE a.allotedflag = 'Y'
		--   AND a.kycreceived = 0
		--   AND a.TxnModified = 0
		--   AND a.Oldtransactionnumber IS NULL
		--   AND a.unitholderid = b.unitholderid
		--   AND b.allkycreceived = 1
		  SELECT DISTINCT a.unitholderid, a.transactionnumber, a.fundid, a.kycreceived
		  FROM consolidatedtxntbl a, KycTrackingDetTbl_Custom b
		 WHERE a.allotedflag = 'Y'
		   AND a.kycreceived = 0
		   AND a.TxnModified = 0
		   AND a.Oldtransactionnumber IS NULL
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::Start
			--AND a.unitholderid = b.entityid
			--AND b.entitytype='U'
			--and b.amcid=(select AMCID from funddemographicstbl where fundid = NVL(fundid_IN, a.fundid) and latestrule<>0)
			--AND b.allkycreceived = 1 
			AND a.unitholderid = b.entityid(+)
			AND NVL(b.entitytype,'U')='U'
			AND NVL(b.amcid,a.sourceentityid)=(select AMCID from funddemographicstbl where fundid = NVL(fundid_IN, a.fundid) and latestrule<>0)
			AND NVL(b.allkycreceived,1) = 1 
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::End
	--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::End
		   AND a.unitholderid = NVL(unitholderid_IN, a.unitholderid)
		   AND a.fundid = NVL(fundid_IN, a.fundid)
		   AND NOT EXISTS (SELECT *
				  FROM KYCTransactionTbl
				 WHERE transactionnumber = a.transactionnumber
				   AND RECEIVED <> 'Y'
				   AND NVL(REQUESTED, 'N') <> 'N')
		--FCIS_12.1.0.0.0$HSBCUK_S15 :: Transaction Completion::Begin:: Lalatendu puhan :: 15-May-2019				   
		   AND NOT EXISTS (SELECT PST.UNITHOLDERID
							FROM UHSTOPCODERESTRICTIONTBL PST ,
							PARAMALLOWOPERATIONSTBL_CUSTOM OPT 
							WHERE PST.STOPCODE = OPT.PARAMVALUE
							AND OPT.STOPINTERFACECODE IN ('10','11') 
							AND PST.UNITHOLDERID =a.unitholderid
							AND a.TRANSACTIONTYPE = '03'
							AND A.ALLOTEDFLAG ='Y'
							AND A.TXNCOMPLETED <> 'Y'
							AND A.REFTYPE <>'PS')
		--FCIS_12.1.0.0.0$HSBCUK_S15 :: Transaction Completion ::End:: Lalatendu puhan :: 15-May-2019
		 ORDER BY a.FundId, a.UnitholderId, transactionnumber;

	CURSOR cTxnForCompletion(unitholderid_IN consolidatedtxntbl.unitholderid%TYPE, fundid_IN consolidatedtxntbl.fundid%TYPE) IS
		SELECT A.*
		,CC.Renunciation--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal :: Starts
		  FROM FundDemographicsTbl B, ConsolidatedTxnTbl A, ClearingTbl D
			,consolidatedtxntbl_custom CC --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal :: Starts
		 WHERE (A.ProductTransaction IS NULL OR A.ProductTransaction <> 'I')
		   AND NVL(A.TransactionSubType, '~') <> 'L'
		   AND B.LatestRule <> 0
		   AND B.FundEnabled <> 0
		   AND B.FundId = A.FundId
		   AND A.RefType NOT IN ('CT', '81', '82')
		   AND A.ReferenceNumber NOT LIKE 'XADJTXN%SYSTEMX'
		   AND A.ReferenceNumber NOT LIKE 'NONTAXSTATUSCHNG'
		   AND NVL(A.TXNCompleted, '~') <> 'Y'
		   --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355  :: 25-JUL-2019 ::  Tanu Shree :: Starts
		   --AND NVL(A.KYCRECEIVED, 0) = 1
		   AND (NVL(A.KYCRECEIVED, 0) = 1 OR tKYCTXN <> 0 )
		   --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355  :: 25-JUL-2019 ::  Tanu Shree :: Ends
		   AND (A.PROVISIONALFLAG = 'C' OR (A.ALLOTEDFLAG = 'Y' AND A.PROVISIONALFLAG IS NULL))
		   AND A.DateAlloted IS NOT NULL
		   AND A.TransactionNumber = D.TransactionNumber(+)
		   AND A.TransactionNumber = CC.TransactionNumber
		   AND A.TxnModified = 0
		   AND A.OLDTRANSACTIONNUMBER IS NULL
		   --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal :: Starts
		   AND a.fundid = NVL(fundid_IN, a.fundid)
		   AND (tUKTxnStatus = 0 OR ( tUKTxnStatus <> 0
		   --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal :: Ends
		   AND (A.ProductID = 'UT' OR NOT EXISTS (SELECT 1
													FROM producttbl
												   WHERE ProdID = A.ProductID
													 AND ProdEnabled <> 0
													 AND producttbl.LatestRule <> 0))
		   AND a.unitholderid = NVL(unitholderid_IN, a.unitholderid)
--FCIS_12.1.0.0.0$HSBCUK_S15 :: Transaction Completion ::Begin:: Lalatendu puhan :: 15-May-2019		   
		   AND NOT EXISTS (SELECT PST.UNITHOLDERID
										FROM UHSTOPCODERESTRICTIONTBL PST ,
										PARAMALLOWOPERATIONSTBL_CUSTOM OPT 
										WHERE PST.STOPCODE = OPT.PARAMVALUE
										AND OPT.STOPINTERFACECODE IN ('10','11') 
										AND PST.UNITHOLDERID =a.unitholderid
										AND A.TRANSACTIONTYPE = '03'
										AND A.ALLOTEDFLAG ='Y'
										--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal :: Starts
										AND PST.effectiveDate 			<= ipAppDate
										AND NVL(PST.ReleaseDate,tHighDate) > ipAppDate
										--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal :: Ends
										AND A.TXNCOMPLETED <> 'Y'
										AND A.REFTYPE <>'PS')			
--FCIS_12.1.0.0.0$HSBCUK_S15 :: Transaction Completion ::End:: Lalatendu puhan :: 15-May-2019				
		   --AND a.fundid = NVL(fundid_IN, a.fundid) move up
		   --FCIS_12.1.0.0.0$HSBCUK_S17 :: Manish Agrawal ::Internal fix to stop txn completion if paiddate/settlement not reached yet :: 12-Jun-2019:: Starts
		    AND NOT EXISTS (SELECT 1 FROM TXNSETTLEMENTTBL ST
								WHERE A.TransactionNumber = ST.TransactionNumber
								AND A.TRANSACTIONTYPE IN('01','02')
								AND A.REFTYPE <> 'PS'
								AND(
									NVL(ST.PAIDDATE,IPAPPDATE + 1 ) > ipAppDate
									OR NVL(ST.SETTLEMENTDUEDATE,IPAPPDATE +1) > ipAppDate
									OR NVL(ST.SETTLEMENTSTATUS,'N') !='S')
							)
							))--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal
			--FCIS_12.1.0.0.0$HSBCUK_S17 :: Manish Agrawal ::Internal fix to stop txn completion if paiddate/settlement not reached yet :: 12-Jun-2019:: Ends
		   --FCIS_14.5.0.0.0$HSBCMINT :: Sprint5.7 :: GLOBALTA-11772 :: Neha Nanhi :: 27-Apr-2022 :: Starts
		    AND (0 = (SELECT DISTINCT FUNCTIONAPPLICABLE FROM ClientCtryamcTbl_CUSTOM CA WHERE CA.AMCID = B.AMCID AND CA.FUNCTIONCODE = 'CONFREDPRESDD')
				 OR (1 = (SELECT DISTINCT FUNCTIONAPPLICABLE FROM ClientCtryamcTbl_CUSTOM CA WHERE CA.AMCID = B.AMCID AND CA.FUNCTIONCODE = 'CONFREDPRESDD')
					 AND NOT EXISTS (SELECT	1 FROM TxnSettlementTbl ST
										WHERE	A.TransactionNumber	 	=		ST.TransactionNumber
										AND 	A.TransactionType	 	=		('03')
										AND 	ST.SettlementStatus 	NOT IN	('R','RS')
										AND		ST.SettlementDueDate 	> 		ipAppDate
									)
					))
			--FCIS_14.5.0.0.0$HSBCMINT :: Sprint5.7 :: GLOBALTA-11772 :: Neha Nanhi :: 27-Apr-2022 :: Ends
		 ORDER BY A.FundId, A.unitholderId, A.TransactionNumber;
		 
	PROCEDURE DBG(P_MSG VARCHAR2) IS
		L_MSG VARCHAR2(32767);
	BEGIN
		L_MSG := 'spAutoUpdtTxnComplete_h_Custom ==>' || P_MSG;
		DEBUG.PR_DEBUG('UT', L_MSG);
	END DBG;
BEGIN
	tApplicationDate := ipAppDate;
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Starts
	spCmnCheckClientCtry('SKIPTXNKYC',tKYCTXN,PkgGlobal.ModuleId);
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Ends
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal :: Starts
	spcmncheckclientctry('UKTXNSTATUS',tUKTxnStatus,ipModuleID);
	SELECT HIGHDATEVALUE INTO tHighDate FROM DEFAULTSTBL WHERE FPKEY = ipModuleID;
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal :: Ends
	ISDebug.Writeline('Start Of spAutoUpdtTxnComplete_h_Custom');
	IF cTxnForKYC%ISOPEN THEN
		CLOSE cTxnForKYC;
	END IF;
	if tKYCTXN = 0 Then--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal 
		ISDebug.Writeline('Before cTxnForKYC');
		FOR EachRec IN cTxnForKYC(ipUnitHolderID, ipFundID)
		LOOP
			BEGIN
				ISDebug.Writeline('Inside cTxnForKYC TransactionNumber : ' || EachRec.transactionnumber);
				UPDATE consolidatedTxnTbl
				   SET kycreceived = 1
				 WHERE unitholderid = EachRec.unitholderid
				   AND transactionnumber = EachRec.transactionnumber
				   AND fundid = EachRec.fundid;
			END;
		END LOOP;
	End if;--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal
	COMMIT;

	IF cTxnForCompletion%ISOPEN THEN
		CLOSE cTxnForCompletion;
	END IF;

	ISDebug.Writeline('Before cTxnForCompletion');

	pkgCompletionTxnTempData := pkgCompletionTxnTempType();
	
	FOR EachRecForCompletion IN cTxnForCompletion(ipUnitHolderID, ipFundID)
	LOOP
		
		ISDebug.Writeline('Inside Loop tRecCount = ' || tRecCount);
		ISDebug.Writeline('EachRecForCompletion.transactionnumber' || EachRecForCompletion.transactionnumber);
		ISDebug.Writeline('Puhan1 Unitholder :-: ' || ipUnitHolderID||' Txn number :-:'||EachRecForCompletion.transactionnumber);
		--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal :: Starts
		--FCIS_14.5.0.0.0$HSBCMINT :: Sprint8.1 :: GLOBALTA-19112 GLOBALTA-18961:: Anjani:: 16-Nov-2022 :: Starts
		spCmnCheckClientCtry('RENUNCIATIONSKP',tRENUNCIATIONSKP,PkgGlobal.ModuleId);
		Dbg('tRENUNCIATIONSKP ' ||tRENUNCIATIONSKP);  
		IF tRENUNCIATIONSKP = 0 THEN 
		--FCIS_14.5.0.0.0$HSBCMINT :: Sprint8.1 :: GLOBALTA-19112 GLOBALTA-18961:: Anjani:: 16-Nov-2022 :: Ends 
		  if tUKTxnStatus <> 0 AND  NVL(EachRecForCompletion.Renunciation,'~') = 'R' Then
			dbg('skip transaction');
			Continue;
		  End If;
		--FCIS_14.5.0.0.0$HSBCMINT :: Sprint8.1 :: GLOBALTA-19112 GLOBALTA-18961:: Anjani:: 16-Nov-2022 :: Starts	
		END IF;
		--FCIS_14.5.0.0.0$HSBCMINT :: Sprint8.1 :: GLOBALTA-19112 GLOBALTA-18961:: Anjani:: 16-Nov-2022 :: Ends 
		--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint22 :: UAT/311:: 30-Aug-2019 :: Manish Agrawal :: Ends
		pkgCompletionTxnTempData.EXTEND;
		tRecCount := pkgCompletionTxnTempData.COUNT;
		pkgCompletionTxnTempData(tRecCount).KEYSTRING := ipKeyString;
		pkgCompletionTxnTempData(tRecCount).TRANSACTIONNUMBER := EachRecForCompletion.transactionnumber;
		pkgCompletionTxnTempData(tRecCount).COMPLETIONDATE := tApplicationDate;
		pkgCompletionTxnTempData(tRecCount).Mod_No := EachRecForCompletion.Mod_No;
		pkgCompletionTxnTempData(tRecCount).TXN_SAVE_TIME := NULL;
		pkgCompletionTxnTempData(tRecCount).TXN_AUTH_TIME := NULL;
	END LOOP;

	ISDebug.Writeline('Before Bulk Insert');

	IF pkgCompletionTxnTempData.COUNT > 0 THEN
		--FCIS_14.4.0.0.0$HSBCMINT :: Sonar Fix :: 05-Aug-2021 :: Starts
		--FORALL i IN pkgCompletionTxnTempData.FIRST .. pkgCompletionTxnTempData.LAST 
		FORALL i IN pkgCompletionTxnTempData.FIRST .. pkgCompletionTxnTempData.LAST SAVE EXCEPTIONS
		--FCIS_14.4.0.0.0$HSBCMINT :: Sonar Fix :: 05-Aug-2021 :: Ends
			INSERT INTO COMPLETIONTXNTEMPTBL VALUES pkgCompletionTxnTempData (i);
	END IF;
	ISDebug.Writeline('After Bulk Insert');
	--Changes rolled back as changes were not required:Manish Agrawal::18-Jun-2019
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Transaction Completion :: Salonee :: 03-Jun-2016
	--spCompleteTransaction is replaced by spCompleteTransaction_h_Custom
	spCompleteTransaction_h_Custom(ipKeyString, ipUserID, tApplicationDate, ipModuleID, NULL);
	SELECT Errorcode, Errornumber, Description
	  INTO tErrorCode, tErrornumber, tErrorMsg
	  FROM Spresulttbl
	 WHERE keystring = ipKeyString
	   AND RowNum = 1;

	spInsertResultTbl(tErrorCode, '', tErrorMsg, 'spAutoUpdtTxnComplete_h_Custom', ipKeystring, tErrornumber);
	DELETE ASYNCPROCESSTBL WHERE ACTIVITY = 'AUTOCOMPLETION';
	COMMIT;
EXCEPTION
	WHEN OTHERS THEN
		ROLLBACK;
		ISDebug.Writeline('----Error in WHEN OTHERS -----' || SQLERRM);
		spInsertResultTbl('I-FAIL', '', SUBSTR(SQLERRM, 1, 150), 'spAutoUpdtTxnComplete_h_Custom', ipKeystring, '20043');
		RETURN;
END spAutoUpdtTxnComplete_h_Custom;
/
