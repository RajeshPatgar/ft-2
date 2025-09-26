CREATE OR REPLACE PROCEDURE spInsertTxnStatus_Custom
(
 ipTransactionNumber	IN		ConsolidatedTxnTbl.TransactionNumber%Type,
 ipUserID				IN		ConsolidatedTxnTbl.Maker_Id%Type DEFAULT 'SYSTEM',
 ipModuleID				IN		Defaultstbl.FPKEY%Type,
 ipCalledFROMStatus		IN 		VARCHAR2,
 opErrorCode			OUT     spResultTbl.ErrorCode%Type,
 opErrorNumber			OUT     spResultTbl.ErrorNumber%Type,
 opErrorMessage			OUT		spResultTbl.Description%Type
)
IS
/*****************************************************************************
This source is part of the Oracle FLEXCUBE Investor Services Software System and is
copyrighted by Oracle Financial Services Software Limited.

All rights reserved.
No part of this work may be reproduced, stored in a retrieval system,
adopted or transmitted in any form or by any means, electronic, mechanical,
photographic, graphic, optic recording or otherwise, translated in any language
or computer language, without the prior written permission of
Oracle Financial Services Software Limited.

Oracle Financial Services Software Limited.
10-11, SDF I, SEEPZ, Andheri (East),
MUMBAI - 400 096.
INDIA

Copyright © 2020 by Oracle Financial Services Software Limited.

Package Name        :  spInsertTxnStatus
Written by          :  Salonee Gandhi
Date of creation    :  03-Oct-2011

**  Changed by          :
**  Change Date         :
**  Change Reason       :
**

** 	Reason				: CRF2443 : to maintain a "Transaction Activity Log Report for dIFferent Transaction Status"
**********************************************************************************************/
	tStatus					TxnStatusLogTbl_Custom.Status%Type := Null;
	tSerialNo				TxnStatusLogTbl_Custom.SerialNo%Type := 0;
	tPaymentMode			ConsolidatedTxnTbl.PaymentMode%Type;
	tProvisionalFlag		ConsolidatedTxnTbl.ProvisionalFlag%Type;
	tTxnCompleted			ConsolidatedTxnTbl.TxnCompleted%Type;
	tPaymentStatus			ConsolidatedTxnTbl.PaymentStatus%Type;
	tAllotedFlag			ConsolidatedTxnTbl.AllotedFlag%Type;
	tStatusChngTime			ConsolidatedTxnTbl.Txn_Save_Time%Type := Null;
	tTxnModIFied			ConsolidatedTxnTbl.TxnModIFied%Type;
	tTransactionType		ConsolidatedTxnTbl.TransactionType%Type;
	tErrorCode				AllocationErrorTbl.ErrorCode%Type;
	tFunctionApplicable		ClientCtryTbl.FunctionApplicable%Type;
	tAuth_Stat				ClearingTbl.Auth_Stat%Type;
	tGrossOrNet				ConsolidatedTxnTbl.GrossOrNet%Type;
	tOldTransactionNumber	ConsolidatedTxnTbl.OldTransactionNumber%Type;
	tFundId					ConsolidatedTxnTbl.FundId%Type;
	tUnitholderId			ConsolidatedTxnTbl.UnitholderId%Type;
	tTimeStamp				AuditTrailHdrTbl.TimeStamp%Type;
	tTxnUserId				AuditTrailHdrTbl.UserId%Type;
	tTxn_Save_Time			ConsolidatedTxnTbl.Txn_Save_Time%Type;
	tMaker_Id				ConsolidatedTxnTbl.Maker_Id%Type;
	--Ketan@ UAT/4372 Start
	tunauthexist			NUMBER;
	--Ketan@ UAT/4372 END
	tReferenceNumber		ConsolidatedTxnTbl.ReferenceNumber%Type;
	tCommunicationMode		ConsolidatedTxnTbl.COMMUNICATIONMODE%Type;
	tRefType				ConsolidatedTxnTbl.RefType%Type;
	tIndex					PLS_INTEGER;
	--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: start
	tDATETIMESTAMP		    ClientCtrytbl.FunctionApplicable%Type; 
	tStatusTimeStamp        TxnStatusLogTbl_Custom.StatusChngTime%Type;
	--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: End
	
	PROCEDURE Dbg (p_msg VARCHAR2) 
	IS
		l_Msg	VARCHAR2 (32767);
	BEGIN
		l_Msg := 'spInsertTxnStatus_Custom ==>'||p_Msg;
		Debug.Pr_Debug('UT' ,l_Msg);
	END Dbg;

BEGIN
	Dbg ('Inside spInsertTxnStatus');
	--it is for TransactionType 01,02,03,05 (or RefType as PS)
	Dbg ('Inside spInsertTxnStatus ipTransactionNumber: ' || ipTransactionNumber);
	Dbg ('Inside spInsertTxnStatus ipUserID: ' || ipUserID || ' and tStatus: ' || tStatus || ' and ipModuleID: ' || ipModuleID || ' and tSerialNo: ' || tSerialNo);
	--is it per transaction?
	SELECT 	NVL (MAX (SerialNo),0)
	INTO 	tSerialNo
	FROM 	TxnStatusLogTbl_Custom
	WHERE 	TransactionNumber = ipTransactionNumber;
	Dbg ('Sal: spInsertTxnStatus.sql : tSerialNo before incrementing: ' || tSerialNo);
	tSerialNo := tSerialNo + 1;
	Dbg ('Sal: spInsertTxnStatus.sql : tSerialNo after incrementing: ' || tSerialNo);
	
	--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: start
	spCmnCheckClientCtry('DATETIMESTAMP',tDATETIMESTAMP,PkgGlobal.ModuleId);
	dbg('tDATETIMESTAMP '||tDATETIMESTAMP);
	
	IF tDATETIMESTAMP = 0 THEN
	 tStatusTimeStamp	:= sfGetLocalTime(ipModuleID);
        ELSE
	 tStatusTimeStamp    := fn_mntstamp;
	END IF;
	--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: End
	
	/*
	BEGIN
		SELECT A.TimeStamp, A.UserID
		INTO tTimeStamp, tTxnUserId
		FROM AuditTrailHdrTbl A
		WHERE A.KeyFieldValue = ipTransactionNumber
		AND A.FormatMode = 1;
	Exception
		When No_Data_Found THEN
			IF tSerialNo > 1 THEN
				BEGIN
					SELECT TxnCreationTime,TxnMaker_Id
					INTO tTimeStamp, tTxnUserId
					FROM TxnStatusLogTbl_Custom
					WHERE TransactionNumber = ipTransactionNumber
					AND RowNum = 1;
				Exception
					When No_Data_Found THEN
						tTimeStamp:=Null;
						tTxnUserId:=Null;
				END;
			END IF;
	END;
	Dbg ('Sal: spInsertTxnStatus.sql : tTimeStamp: ' || tTimeStamp || ' and tTxnUserId: ' || tTxnUserId);
	*/
	--new code
	Dbg ('Sal: spInsertTxnStatus.sql : ipCalledFROMStatus: ' || ipCalledFROMStatus);
	IF ipCalledFromStatus <> 'SAVE' THEN
		/*Start FCIS_12.3.0.0.0$HSBCHK_R3 :: Sathiss :: DEV - bulk collect :: 12-May-2017*/
		IF pkgTransactionBll.pkgTxnAddInfo.TxnMode = 1 AND pkgTransactionBll.pkgTxnAddInfo.CalledFrom IN ('B','S') THEN
			tAllotedFlag			:= NULL;
			tFundID					:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.FundID;
			tUnitHolderID			:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.UnitHolderID;
			tTransactionType		:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionType;
			tGrossOrNet				:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.GrossOrNet;
			tOldTransactionNumber	:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.OldTransactionNumber;
			tPaymentMode			:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.PaymentMode;
			tTxn_Save_Time			:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.Txn_Save_Time;
			tReferenceNumber		:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.ReferenceNumber;
			tCommunicationMode		:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.CommunicationMode;
			tRefType				:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.RefType;
			tAuth_Stat				:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.Auth_Stat;
			tMaker_ID				:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.Maker_ID;
		ELSE
		/*End FCIS_12.3.0.0.0$HSBCHK_R3 :: Sathiss :: DEV - bulk collect :: 12-May-2017*/
			BEGIN
				SELECT 	c.FundId, c.UnitholderId,c.ProvisionalFlag, c.TxnCompleted, c.PaymentStatus, c.AllotedFlag ,
						c.TransactionType, c.GrossOrNet, c.OldTransactionNumber, c.PaymentMode, c.Txn_Save_Time, c.Maker_Id, c.ReferenceNumber, COMMUNICATIONMODE, RefType
				INTO 	tFundId, tUnitholderId, tProvisionalFlag, tTxnCompleted, tPaymentStatus, tAllotedFlag,
						tTransactionType, tGrossOrNet, tOldTransactionNumber, tPaymentMode, tTxn_Save_Time, tMaker_Id, tReferenceNumber, tCommunicationMode, tRefType
				FROM 	ConsolidatedTxnTbl c
				WHERE 	c.TransactionNumber = ipTransactionNumber;
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
					tProvisionalFlag := NULL;
					tTxnCompleted := 'N';
					tPaymentStatus := NULL;
					tAllotedFlag := 'N';
					tGrossOrNet := 'G';
					tOldTransactionNumber := NULL;
					tPaymentMode := 'C';
			END;
		END IF;
		Dbg ('Sal: tProvisionalFlag: ' || tProvisionalFlag || ' and tTxnCompleted: ' || tTxnCompleted || ' and tPaymentStatus: ' || tPaymentStatus);
		Dbg (' and tAllotedFlag: ' || tAllotedFlag || ' and tGrossOrNet: ' || tGrossOrNet || ' and tOldTransactionNumber: ' || tOldTransactionNumber);
		Dbg (' and tFundId: ' || tFundId || ' and tUnitholderId: ' || tUnitholderId || ' and tPaymentMode: ' || tPaymentMode);
		Dbg (' and tCommunicationMode: ' || tCommunicationMode || ' and tRefType: ' || tRefType);
		Dbg (' ReferenceNumber: ' || tReferenceNumber);
		IF tAllotedFlag = 'N' THEN --FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1401/#1403/#1404 :: Salonee :: 21-Jul-2016
			BEGIN
				SELECT 	e.ErrorCode
				INTO 	tErrorCode
				FROM 	AllocationErrorTbl e
				WHERE 	e.TransactionNumber 	= ipTransactionNumber
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1401/#1403/#1404 :: Salonee :: 21-Jul-2016 :: Start
				AND 	e.TimeStamp				= (SELECT MAX(TimeStamp)
													FROM AllocationErrorTbl
													WHERE TransactionNumber = e.TransactionNumber)
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1401/#1403/#1404 :: Salonee :: 21-Jul-2016 :: End
				;
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
					tErrorCode	:=	NULL;
			END;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1401/#1403/#1404 :: Salonee :: 21-Jul-2016 :: Start
		ELSE
			tErrorCode	:=	NULL;
		END IF;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT R1 :: #1401/#1403/#1404 :: Salonee :: 21-Jul-2016 :: End
		spCmnCheckClientCtry ('BERMUDASPECIFIC', tFunctionApplicable, ipModuleID);
		BEGIN
			SELECT 	Auth_Stat
			INTO 	tAuth_Stat
			FROM 	ClearingTbl
			WHERE	TransactionNumber=ipTransactionNumber;
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				tAuth_Stat := NULL;
		END;
		Dbg ('Sal: tErrorCode: ' || tErrorCode || ' and tFunctionApplicable: ' || tFunctionApplicable || ' and tAuth_Stat: ' || tAuth_Stat);
	END IF;
	IF ipCalledFROMStatus = 'SAVE' THEN
		/*Start FCIS_12.3.0.0.0$HSBCHK_R3 :: Sathiss :: DEV - bulk collect :: 12-May-2017*/
		IF pkgTransactionBll.pkgTxnAddInfo.TxnMode = 1 AND pkgTransactionBll.pkgTxnAddInfo.CalledFrom IN ('B','S') THEN
			tAllotedFlag			:= NULL;
			tFundID					:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.FundID;
			tUnitHolderID			:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.UnitHolderID;
			tTransactionType		:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.TransactionType;
			tGrossOrNet				:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.GrossOrNet;
			tOldTransactionNumber	:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.OldTransactionNumber;
			tPaymentMode			:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.PaymentMode;
			tTxn_Save_Time			:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.Txn_Save_Time;
			tReferenceNumber		:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.ReferenceNumber;
			tCommunicationMode		:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.CommunicationMode;
			tRefType				:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.RefType;
			tAuth_Stat				:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.Auth_Stat;
			tMaker_ID				:= pkgTransactionBll.pkgTxn.v_consolidatedtxntbl.Maker_ID;
		ELSE
		/*End FCIS_12.3.0.0.0$HSBCHK_R3 :: Sathiss :: DEV - bulk collect :: 12-May-2017*/
			BEGIN
				SELECT 	FundId, UnitholderId, TxnModIFied, Txn_Save_Time, Maker_Id, ReferenceNumber, COMMUNICATIONMODE, RefType
				INTO 	tFundId, tUnitholderId, tTxnModIFied, tTxn_Save_Time, tMaker_Id, tReferenceNumber, tCommunicationMode, tRefType
				FROM 	ConsolidatedTxnTbl
				WHERE 	TransactionNumber=ipTransactionNumber
				AND 	Auth_Stat = 'U';
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
					BEGIN
						SELECT 	FundId, UnitholderId, TxnModIFied, Txn_Save_Time, Maker_Id, ReferenceNumber, COMMUNICATIONMODE, RefType
						INTO 	tFundId, tUnitholderId, tTxnModIFied, tTxn_Save_Time, tMaker_Id, tReferenceNumber, tCommunicationMode, tRefType
						FROM 	ConsolidatedTxnTbl
						WHERE 	TransactionNumber=ipTransactionNumber;
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							tTxnModIFied:=0;
						--Joseph R K @ HSBC UAT 12.3/102 on 24th March 2017 start
						--During txn upload, txn insertion into tables happen much later only
						--Hence, FundID, UnitholderId,TxnCreationTime,TxnMakerId,REFERENCENUMBER,COMMUNICATIONMODE,REFTYPE all go null.
						Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID--*-->'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID);
						Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.UnitholderId--*-->'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.UnitholderId);
						Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Txn_Save_Time--*-->'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Txn_Save_Time);
						Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Maker_Id--*-->'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Maker_Id);
						Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.REFERENCENUMBER--*-->'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.REFERENCENUMBER);
						Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.COMMUNICATIONMODE--*-->'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.COMMUNICATIONMODE);
						Dbg('pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.REFTYPE--*-->'||pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.REFTYPE);
						tFundId := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID;
						tUnitholderId := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.UnitholderId;						
						tTxn_Save_Time := NVL(pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Txn_Save_Time,pkgGlobal.Appdate);
						tMaker_Id := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Maker_Id;
						tREFERENCENUMBER := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.REFERENCENUMBER;
						tCOMMUNICATIONMODE := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.COMMUNICATIONMODE;
						tREFTYPE := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.REFTYPE;
						--Joseph R K @ HSBC UAT 12.3/102 on 24th March 2017 end
					END;
			END;
		END IF;
		Dbg ('Sal: tFundId: ' || tFundId || ' and tUnitholderId: ' || tUnitholderId || ' and tTxnModIFied: ' || tTxnModIFied);
		Dbg (' ReferenceNumber: ' || tReferenceNumber);
		Dbg (' and tCommunicationMode: ' || tCommunicationMode || ' and tRefType: ' || tRefType);
		IF NVL(tTxnModIFied,0) = 1 THEN
			tStatus := 'Transaction Modified';
		ELSE
			--Ketan@ UAT/4372
			SELECT 	COUNT (1)
			INTO 	tunauthexist
			FROM 	TxnStatusLogTbl_Custom
			WHERE 	TransactionNumber 	= ipTransactionNumber
			AND 	UPPER (Status) 		= 'UNAUTHORIZED';
			IF tunauthexist > 0 THEN
				RETURN;
			END IF;
			--Ketan@ UAT/4372
			tStatus := 'Unauthorized';
		END IF;
	ELSIF ipCalledFROMStatus IN ('AUTHORIZE','ALLOCATION') AND tOldTransactionNumber IS NULL THEN
		--Ketan@ UAT/4372
		SELECT 	COUNT (1)
		INTO 	tunauthexist
		FROM 	TxnStatusLogTbl_Custom
		WHERE	TransactionNumber 	= ipTransactionNumber
		AND 	UPPER (Status) 		= 'UNAUTHORIZED';

		IF tunauthexist = 0 THEN
			IF NOT pkgTxnBll_Custom.pkgBulkSkipKernel THEN /*FCIS_12.3.0.0.0$HSBCHK_R3 :: Sathiss :: DEV - bulk collect :: 12-May-2017*/
				tIndex := pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom.COUNT + 1;
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).SerialNo 			:= 1;
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).TransactionNumber 	:= ipTransactionNumber;
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).FundID 				:= tFundID;
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).UnitHolderID 		:= tUnitHolderID;
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).Status 				:= 'Unauthorized';
				--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: start
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).StatusChngTime 		:= tStatusTimeStamp;--sfGetLocalTime(ipModuleID),
				--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: End				
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).UserID 				:= ipUserID;
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).TxnCreationTime 	:= NVL (tTimeStamp, tTxn_Save_Time);
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).TxnMakerID 			:= NVL (tTxnUserID, tMaker_ID);
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).ReferenceNumber 	:= tReferenceNumber;
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).CommunicationMode	:= tCommunicationMode;
				pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).RefType 			:= tRefType;
			ELSE
				INSERT INTO TxnStatusLogTbl_Custom
				(
					SerialNo,
					TransactionNumber,
					FundId,
					UnitholderId,
					Status,
					StatusChngTime,
					UserId,
					TxnCreationTime,
					TxnMakerId,
					ReferenceNumber,
					COMMUNICATIONMODE,
					RefType
				)
				VALUES
				(
					1,			--tSerialNo,
					ipTransactionNumber,
					tFundId,
					tUnitholderId,
					'Unauthorized',
					--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: start
					tStatusTimeStamp,--sfGetLocalTime(ipModuleID),
					--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: End
					ipUserID,
					NVL(tTimeStamp,tTxn_Save_Time),
					NVL(tTxnUserId,tMaker_Id),
					tReferenceNumber,
					tCommunicationMode,
					tRefType
				);
			END IF;
			tSerialNo := 2;
		END IF;
	  	--Ketan@ UAT/4372 END

		IF tAllotedFlag = 'Y' THEN
			IF tProvisionalFlag = 'P' THEN
				IF  tPaymentStatus = 'I' THEN
					tStatus := 'Alloted and Incomplete';
				ELSE
					tStatus := 'Provisionally Alloted';
				END IF;
			ELSE
				IF tTxnCompleted = 'Y' THEN
					tStatus := 'Transaction Completed';
				ELSE
					tStatus := 'Alloted';
				END IF;
			END IF;
		ELSE
			IF tTransactionType = '03' THEN
				IF tErrorCode IS Null THEN
					tStatus := 'Pending Allocation';
				ELSE
					IF tFunctionApplicable = 0 THEN
						tStatus := 'Pending Allocation';
					ELSE
						tStatus := 'Transaction Not Allocated';
					END IF;
				END IF;
			ELSIF tTransactionType = '02' THEN
				IF tErrorCode IS Null THEN
					IF  tPaymentStatus = 'I' THEN
						tStatus := 'Incomplete Transaction Enrichment';
					ELSIF  tPaymentStatus = 'C' THEN
						tStatus := 'Complete Transaction Enrichment';
					ELSE
						IF tPaymentMode = 'C' OR tPaymentMode IS Null THEN
							tStatus := 'Pending Allocation';
						ELSE
							IF tAuth_Stat IS Null THEN
								IF tGrossOrNet = 'G' THEN
									tStatus := 'Payment Not Cleared';
								ELSE
									IF tAllotedFlag = 'N' THEN
										tStatus := 'Pending Allocation';
									ELSE
										tStatus := 'Payment Not Cleared';
									END IF;
								END IF;
							ELSE
								tStatus := 'Pending Allocation';
							END IF;
						END IF;
					END IF;
				ELSE
					IF tFunctionApplicable = 0 THEN
						tStatus := 'Pending Allocation';
					ELSE
						tStatus := 'Transaction Not Allocated';
					END IF;
				END IF;
			ELSE
				tStatus := 'Pending Allocation';
			END IF;
		END IF;
	ELSIF ipCalledFROMStatus = 'COMPLETE' THEN
		IF tTxnCompleted = 'Y' THEN
			tStatus := 'Transaction Completed';
		END IF;
	ELSIF ipCalledFROMStatus = 'REVERSE' AND tOldTransactionNumber IS NOT Null THEN
		IF tAllotedFlag = 'Y' THEN
			tStatus := 'Reversed/Amended after allocation';
		ELSE
			tStatus := 'Reversed/Amended before allocation';
		END IF;
		Dbg('tOldTransactionNumber: ' || tOldTransactionNumber);
		--To Insert the modIFied transaction details
		BEGIN
			SELECT TransactionNumber
			INTO tOldTransactionNumber
			FROM ConsolidatedTxnTbl C
			WHERE c.OldTransactionNumber=ipTransactionNumber
			AND c.TransactionNumber <> ipTransactionNumber;
			Dbg('Sal :inserting modIFied txn tOldTransactionNumber in ConsolidatedTxnTbl: ' || tOldTransactionNumber);
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				SELECT TransactionNumber
				INTO tOldTransactionNumber
				FROM ConsolidatedTxnTbl C
				WHERE c.OldTransactionNumber=ipTransactionNumber
				AND c.TransactionNumber <> ipTransactionNumber
				AND c.Auth_Stat='U';
		END;
		Dbg('Sal :inserting modIFied txn tOldTransactionNumber: ' || tOldTransactionNumber);
		INSERT INTO TxnStatusLogTbl_Custom
			(
				SerialNo,
				TransactionNumber,
				FundId,
				UnitholderId,
				STATUS,
				STATUSCHNGTIME,
				USERID,
				TXNCREATIONTIME,
				TXNMAKERID,
				ReferenceNumber,
				COMMUNICATIONMODE,
				RefType
			)
			VALUES
			(
				1,							--tSerialNo,
				tOldTransactionNumber,
				tFundId,
				tUnitholderId,
				tStatus,
				--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: start
				tStatusTimeStamp,--sfGetLocalTime(ipModuleID),
				--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: End
				ipUserID,
				NVL(tTimeStamp,tTxn_Save_Time),
				NVL(tTxnUserId,tMaker_Id),
				tReferenceNumber,
				tCommunicationMode,
				tRefType
			);
	ELSIF ipCalledFROMStatus = 'DELETE' THEN
		Dbg('Inside for Delete');
		tStatus := 'Transaction deleted';
		tFundId  := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.FundID;
		tUnitholderId := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.UnitHolderID;
		tTxn_Save_Time := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Txn_Save_Time;
		tMaker_Id := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.Maker_Id;
		tReferenceNumber := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.ReferenceNumber;
		tCommunicationMode := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.COMMUNICATIONMODE;
		tRefType := pkgtransactionbll.pkgtxn.v_consolidatedtxntbl.RefType;
		IF tTxn_Save_Time IS NULL THEN
			BEGIN
				SELECT TxnCreationTime
				INTO 	tTxn_Save_Time
				FROM 	TxnStatusLogTbl_Custom
				WHERE 	TransactionNumber 	= ipTransactionNumber
				AND 	ROWNUM 				= 1;
			EXCEPTION
				WHEN OTHERS THEN
					Dbg('In when others for delete...'||substr(sqlerrm,1,255));
			END;
			Dbg (' tTxn_Save_Time: ' || tTxn_Save_Time);
		END IF;
		Dbg (' and tFundId: ' || tFundId || ' and tUnitholderId: ' || tUnitholderId || ' and tTxn_Save_Time: ' || tTxn_Save_Time|| ' and tMaker_Id: ' || tMaker_Id|| ' and tReferenceNumber: ' || tReferenceNumber);
		Dbg (' and tCommunicationMode: ' || tCommunicationMode || ' and tRefType: ' || tRefType);
	END IF;
	--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: start
	IF tDATETIMESTAMP = 0 THEN
	tStatusChngTime	:= sfGetLocalTime(ipModuleID);
    ELSE
	tStatusChngTime := fn_mntstamp;
	END IF;
	--FCIS_14.6.0.0.0$HSBCMINT :: PROD:: HSSIS-28120 :: Aman :: 17-Mar2023 :: end
	Dbg ('tStatus: ' || tStatus || ' and tStatusChngTime: ' || tStatusChngTime);

	IF tTxn_Save_Time IS NULL THEN
		BEGIN
			SELECT 	TxnCreationTime
			INTO 	tTxn_Save_Time
			FROM 	TxnStatusLogTbl_Custom
			WHERE 	TransactionNumber 	= ipTransactionNumber
			AND 	ROWNUM 				= 1;
		EXCEPTION
			WHEN OTHERS THEN
				Dbg ('In when others for TxnCreationTime...' || SUBSTR (SQLERRM,1,200));
		END;
		Dbg ('tTxn_Save_Time: ' || tTxn_Save_Time);
	END IF;

	IF tStatus IS NOT NULL THEN
		--FCIS_12.4.0.0.0$HSBCHK_Sprint_6 :: Sathiss :: BSTA-5531-Clear Fund Txn Date Override :: 04-Sep-2020 :: Start
		-- bulk upload edit mode, direct insert is happening 4 all custom DDL
		/*FCIS_12.3.0.0.0$HSBCHK_R3 :: Sathiss :: DEV - bulk collect :: 12-May-2017*/
		IF 	NOT pkgTxnBll_Custom.pkgBulkSkipKernel
			AND NOT
			(
			 pkgTransactionBll.pkgTxnAddInfo.CalledFrom = 'B'
			 AND
			 pkgTransactionBll.pkgTxnAddInfo.TxnMode = 2
			) 
		THEN
		--FCIS_12.4.0.0.0$HSBCHK_Sprint_6 :: Sathiss :: BSTA-5531-Clear Fund Txn Date Override :: 04-Sep-2020 :: End
			tIndex := pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom.COUNT + 1;
			Dbg ('pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom.COUNT  : ' || pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom.COUNT );
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).SerialNo 			:= tSerialNo;
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).TransactionNumber 	:= ipTransactionNumber;
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).FundID 				:= tFundID;
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).UnitHolderID 		:= tUnitHolderID;
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).Status 				:= tStatus;
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).StatusChngTime 		:= tStatusChngTime;
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).UserID 				:= ipUserID;
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).TxnCreationTime 	:= NVL (tTimeStamp, tTxn_Save_Time);
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).TxnMakerID 			:= NVL (tTxnUserID, tMaker_ID);
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).ReferenceNumber 	:= tReferenceNumber;
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).CommunicationMode	:= tCommunicationMode;
			pkgTxnBll_Custom.pkgTxnStatusLogTbl_Custom (tIndex).RefType 			:= tRefType;
		ELSE
			INSERT INTO TxnStatusLogTbl_Custom
			(
				SerialNo,
				TransactionNumber,
				FundId,
				UnitholderId,
				Status,
				StatusChngTime,
				UserID,
				TxnCreationTime,
				TxnMakerId,
				ReferenceNumber,
				COMMUNICATIONMODE,
				RefType
			)
			VALUES
			(
				tSerialNo,
				ipTransactionNumber,
				tFundId,
				tUnitholderId,
				tStatus,
				tStatusChngTime,
				ipUserID,
				NVL (tTimeStamp,tTxn_Save_Time),
				NVL (tTxnUserId,tMaker_Id),
				tReferenceNumber,
				tCommunicationMode,
				tRefType
			);
		END IF;
	END IF;
	opErrorCode         := 'I-SUCCESS';
    opErrorNumber       :=  20056;
    opErrorMessage      := 'SUCCESSFULLY INSERT IN TxnStatusLogTbl_Custom';
	Dbg ('Inside spInsertTxnStatus opErrorCode: ' || opErrorCode || ' and opErrorNumber: ' || opErrorNumber || ' and opErrorMessage: ' || opErrorMessage);
    Dbg('Inside spInsertTxnStatus SUCCESSFULLY INSERT IN TxnStatusLogTbl_Custom');
EXCEPTION
	WHEN OTHERS THEN
		Dbg ('Inside spInsertTxnStatus : in exception: ' || SQLERRM);
		opErrorCode 	:= 'E-SQLERR';
        opErrorNumber   :=  20058;
        opErrorMessage  := SUBSTR (SQLERRM,100);
END spInsertTxnStatus_Custom;
/