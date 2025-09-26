CREATE OR REPLACE PROCEDURE spCompleteTransaction_h_Custom(ipKeyString  IN SPResultTbl.KeyString%TYPE,
														   ipUserID     IN ConsolidatedTxnTbl.Maker_ID%TYPE,
														   ipAppDate    IN SysparamTbl.DateToday%TYPE,
														   ipModuleID   IN ConsolidatedTxnTbl.ModuleID%TYPE,
														   ipCommitFlag IN VARCHAR2 := NULL) IS

	tErrorCode       SPResultTbl.ErrorCode%TYPE;
	tErrorNumber     SPResultTbl.ErrorNumber%TYPE;
	tErrorMsg        SPResultTbl.Description%TYPE;
	tErrorTable      SPResultTbl.TableName%TYPE;
	tErrorProc       SPResultTbl.ProcedureName%TYPE;
	tRecCount        INTEGER;
	tCountUPDNo      INTEGER;
	tCompletionTxnNo ConsolidatedTxnTbl.TransactionNumber%TYPE;
	tDateAlloted     DATE;
	tClearingDate    DATE;

	tUnitholderID  UNITHOLDERTBL.UNITHOLDERID%TYPE;
	--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::Start
	--tUHKYCReceived UNITHOLDERDETAILTBL.ALLKYCRECEIVED%TYPE;
	tUHKYCReceived KycTrackingDetTbl_Custom.ALLKYCRECEIVED%TYPE;
	tFundID  	     ConsolidatedTxnTbl.FUNDID%TYPE;
	tAmcID 		     FundDemographicsTbl.AMCID%TYPE;
	--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::End
	
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Transaction Completion :: Salonee :: 03-Jun-2016   :: Start
	--Salonee @HSBC FCIS6.5 CRF2443 Transaction Activity Log Report 03-Oct-2011 Start
	pkgCalledFromStatus VARCHAR2(15) := 'COMPLETE';
	--Salonee @HSBC FCIS6.5 CRF2443 Transaction Activity Log Report 03-Oct-2011 End
	--FCIS_12.1.0.0.0$HSBCHK_R1 :: Transaction Completion :: Salonee :: 03-Jun-2016   :: End
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Starts
	tKYCTXN	ClientCtrytbl.FunctionApplicable%Type; 
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Ends
	CURSOR cTxnForCompletion IS
		SELECT * FROM CompletionTxnTempTbl WHERE KeyString = ipKeyString;

	CURSOR c_ConfRec(TxnNumber_In ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
		SELECT TransactionNumber, LinkTransactionNumber, FundID, UnitHolderID, TransactionDate
		  FROM AgeingTbl
		 WHERE LinkTransactionNumber = TxnNumber_In
		   AND SUBSTR(TransactionNumber, 1, 2) = '03';

	NotToProceedErr EXCEPTION;
	ContinueWithNextRec EXCEPTION;

	PROCEDURE DBG(P_MSG VARCHAR2) IS
		L_MSG VARCHAR2(32767);
	BEGIN
		L_MSG := 'spCompleteTransaction_h_Custom ==>' || P_MSG;
		DEBUG.PR_DEBUG('UT', L_MSG);
	END DBG;

	PROCEDURE spLogTxnCompletionError IS
	BEGIN
	
		DBG('ipKeyString' || ipKeyString);
		DBG('tCompletionTxnNo' || tCompletionTxnNo);
		DBG('tErrorCode' || tErrorCode);
		DBG('tErrorMsg' || tErrorMsg);
		DBG('tErrorNumber' || tErrorNumber);
	
		INSERT INTO CompletionTxnErrorLogTbl
			(KeyString, TransactionNumber, ErrorCode, TableName, ErrorDescription, ErrorNumber, SubRoutineName, ProcessDate, ServerDate)
		VALUES
			(ipKeyString,
			 tCompletionTxnNo,
			 NVL(tErrorCode, 'E-ERROR'),
			 tErrorTable,
			 NVL(tErrorMsg, 'Application error'),
			 NVL(tErrorNumber, 20065),
			 tErrorProc,
			 ipAppDate,
			 sfGetLocalTime(ipModuleID));
	
		DBG('Message inserted into CompletionTxnErrorLogTbl');
	
		IF NVL(ipCommitFlag, '~') = '~' THEN
			COMMIT;
		END IF;
	
	EXCEPTION
		WHEN OTHERS THEN
			DBG('When others in spLogTxnCompletionError' || SUBSTR(SQLERRM, 1, 255));
			NULL;
	END;

	PROCEDURE spRollBackCompletionTxn IS
	BEGIN
	
		IF NVL(ipCommitFlag, '~') = '~' THEN
			ROLLBACK;
		END IF;
	
		DELETE FROM CompletionTxnTempTbl WHERE Keystring = ipKeystring;
	
		IF NVL(ipCommitFlag, '~') = '~' THEN
			COMMIT;
		END IF;
	END;

BEGIN

	DBG('------Inside spCompleteTransaction_h_Custom, validating mandatory values');
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 :: Tanu Shree :: Starts
	spCmnCheckClientCtry('SKIPTXNKYC',tKYCTXN,PkgGlobal.ModuleId);
	--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 :: Tanu Shree ::Ends

	IF NVL(ipKeyString, '~') = '~' THEN
		tErrorCode   := 'E-KEYNULL';
		tErrorNumber := 22722;
		tErrorMsg    := 'KeyString cannot be Null';
		tErrorProc   := 'spCompleteTransaction_h_Custom';
		RAISE NotToProceedErr;
	END IF;

	IF NVL(ipUserId, '~') = '~' THEN
		tErrorCode   := 'E-MAKER_ID';
		tErrorNumber := 22745;
		tErrorMsg    := 'UserID cannot be Null';
		tErrorProc   := 'spCompleteTransaction_h_Custom';
		RAISE NotToProceedErr;
	END IF;

	IF ipAppDate IS NULL THEN
		tErrorCode   := 'E-NOAPPDATE';
		tErrorNumber := 22940;
		tErrorMsg    := 'Application Date not passed.';
		tErrorProc   := 'spCompleteTransaction_h_Custom';
		RAISE NotToProceedErr;
	END IF;

	IF NVL(ipModuleID, '~') = '~' THEN
		tErrorCode   := 'E-MODULEID';
		tErrorNumber := 20327;
		tErrorMsg    := 'Module ID cannot be Null';
		tErrorProc   := 'spCompleteTransaction_h_Custom';
		RAISE NotToProceedErr;
	END IF;

	IF cTxnForCompletion%ISOPEN THEN
		CLOSE cTxnForCompletion;
	END IF;

	tCompletionTxnNo := NULL;

	FOR EachCompleteRec IN cTxnForCompletion
	LOOP
		BEGIN
			tCountUPDNo := 0;
		
			tCompletionTxnNo := EachCompleteRec.TransactionNumber;
		
			BEGIN
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::Start
				--SELECT Mod_No, DateAlloted, ClearingDate, UnitholderId
				  --INTO tCountUPDNo, tDateAlloted, tClearingDate, tUnitholderID
				  --FROM ConsolidatedTxnTbl
				  
				SELECT Mod_No, DateAlloted, ClearingDate, UnitholderId, FundID
				  INTO tCountUPDNo, tDateAlloted, tClearingDate, tUnitholderID, tFundID
				  FROM ConsolidatedTxnTbl
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::End	
				 WHERE TransactionNumber = EachCompleteRec.TransactionNumber
				   AND NVL(ProvisionalFlag, '~') = DECODE(TransactionType, '01', 'C', '02', 'C', '~')
				   AND AllotedFlag = 'Y'
				   AND NVL(TxnCompleted, '~') <> 'Y'
				   --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 :: Tanu Shree :: Starts
				   --AND NVL(KYCReceived, 0) = 1
				    AND ( NVL(KYCReceived, 0) = 1 OR tKYCTXN <> 0)
					--FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 :: Tanu Shree :: Ends
				   AND TxnModified = 0;
			
			EXCEPTION
				WHEN NO_DATA_FOUND THEN
					DBG('Transaction not eligible for completion. Transaction should be Alloted,Settled and All KYC document should be received:' ||
						EachCompleteRec.TransactionNumber);
					tErrorCode   := 'E-NORECFORCOMP';
					tErrorNumber := 26031;
					tErrorMsg    := 'Transaction not eligible for completion. Transaction should be Alloted,Settled and All KYC document should be received.';
					tErrorTable  := 'ConsolidatedTxnTbl';
					tErrorProc   := 'spCompleteTransaction_h_Custom';
					RAISE ContinueWithNextRec;
			END;
		
			IF tCountUPDNo <> EachCompleteRec.Mod_No THEN
				tErrorCode   := 'E-CNTUPDSRL';
				tErrorNumber := 20086;
				tErrorMsg    := 'Count update serial number is Not matching for the transaction:' || EachCompleteRec.TransactionNumber;
				tErrorTable  := 'ConsolidatedTxnTbl';
				tErrorProc   := 'spCompleteTransaction_h_Custom';
				RAISE ContinueWithNextRec;
			END IF;
		
			IF tDateAlloted > EachCompleteRec.CompletionDate THEN
				DBG('Transaction alloted date cannot be greater than the completion date:' || EachCompleteRec.TransactionNumber);
				tErrorCode   := 'E-INVALIDALLOCDATE';
				tErrorNumber := 26032;
				tErrorMsg    := 'Transaction alloted date cannot be greater than the transaction completion date';
				tErrorTable  := 'ConsolidatedTxnTbl';
				tErrorProc   := 'spCompleteTransaction_h_Custom';
				RAISE ContinueWithNextRec;
			
			END IF;
		
			IF NVL(tClearingDate, TO_DATE('01-01-1900', 'DD-MM-YYYY')) > EachCompleteRec.CompletionDate THEN
				DBG('Transaction clearing date cannot be greater than the transaction completion date.:' || EachCompleteRec.TransactionNumber);
				tErrorCode   := 'E-INVALIDCLEARDATE';
				tErrorNumber := 26033;
				tErrorMsg    := 'Transaction clearing date cannot be greater than the transaction completion date.';
				tErrorTable  := 'ConsolidatedTxnTbl';
				tErrorProc   := 'spCompleteTransaction_h_Custom';
				RAISE ContinueWithNextRec;
			END IF;
		
			IF SUBSTR(EachCompleteRec.TransactionNumber, 1, 2) = '03' THEN
			
				DBG('Fetching data from AllocationTbl, for::' || EACHCOMPLETEREC.TRANSACTIONNUMBER);
			
				BEGIN
				
					SELECT DISTINCT ConfirmationDate
					  INTO tDateAlloted
					  FROM AllocationTbl
					 WHERE TransactionNumber = EachCompleteRec.TransactionNumber;
				
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						DBG('Transaction not eligible for completion. Transaction should be Alloted,Settled and All KYC document should be received:' ||
							EachCompleteRec.TransactionNumber);
						tErrorCode   := 'E-NORECFORCOMP';
						tErrorNumber := 20037;
						tErrorMsg    := 'Transaction not eligible for completion. Transaction should be Alloted,Settled and All KYC document should be received.';
						tErrorTable  := 'ConsolidatedTxnTbl';
						tErrorProc   := 'spCompleteTransaction_h_Custom';
						RAISE ContinueWithNextRec;
				END;
			
				IF NVL(tDateAlloted, TO_DATE('01-01-1900', 'DD-MM-YYYY')) > EachCompleteRec.CompletionDate THEN
					DBG('Transaction confirmation date cannot be greater than the transaction completion date:' || EachCompleteRec.TransactionNumber);
					tErrorCode   := 'E-INVALIDCLEARDATE';
					tErrorNumber := 20086;
					tErrorMsg    := 'Transaction confirmation date cannot be greater than the transaction completion date.';
					tErrorTable  := 'ConsolidatedTxnTbl';
					tErrorProc   := 'spCompleteTransaction_h_Custom';
					RAISE ContinueWithNextRec;
				END IF;
			END IF;
		
			tRecCount := 0;
			DBG('SUBSTR(TransactionNumber,1,2) ' || SUBSTR(EachCompleteRec.TransactionNumber, 1, 2));
			IF NOT SUBSTR(EachCompleteRec.TransactionNumber, 1, 2) IN ('02', '01') THEN
			
				DBG('Outflow Validations check for Completion');
				DBG('EachCompleteRec.TransactionNumber ' || EachCompleteRec.TransactionNumber);
				DBG('Before Fetch >> tRecCount ' || tRecCount);
			
				SELECT COUNT(1)
				  INTO tRecCount
				  FROM AgeingTbl, Consolidatedtxntbl
				 WHERE AgeingTbl.TransactionNumber = EachCompleteRec.TransactionNumber
				   AND Consolidatedtxntbl.Transactionnumber = AgeingTbl.Linktransactionnumber
				   AND AgeingTbl.TransactionNumber <> AgeingTbl.Linktransactionnumber
				   AND NVL(Consolidatedtxntbl.Txncompleted, 'N') = 'N';
			
				DBG('After Fetch >> tRecCount ' || tRecCount);
			
				IF tRecCount > 0 THEN
					tErrorCode   := 'E-NORECFORCOMP';
					tErrorNumber := 26031;
					tErrorMsg    := 'Transaction not eligible for completion. Linked Inflows are not Completed';
					tErrorTable  := 'ConsolidatedTxnTbl';
					tErrorProc   := 'spCompleteTransaction_h_Custom';
					RAISE ContinueWithNextRec;
				END IF;
			
			END IF;
		
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::Start
				   --SELECT NVL(ALLKYCRECEIVED, 0)
				   --INTO tUHKYCReceived
			       --FROM UNITHOLDERDETAILTBL
			       --WHERE UNITHOLDERID = tUnitholderID
			       --AND Rownum = 1;
				   SELECT   AmcID
					 INTO   tAmcId
				   FROM   FundDemographicsTbl 
				   WHERE  FundID     =  tFundID
				   AND   LatestRule   <> 0;
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::Start
				BEGIN
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::End
				   SELECT distinct NVL(ALLKYCRECEIVED, 0)
					 INTO tUHKYCReceived
			       FROM KycTrackingDetTbl_Custom
			       WHERE EntityID = tUnitholderID
			       AND   EntityType = 'U'
			       AND   AmcID = tAmcID;
			   --AND Rownum = 1;
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::Start
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						tUHKYCReceived	 :=	0;
					WHEN OTHERS THEN
						tUHKYCReceived	 :=	0;
				END;
			--FCIS_14.4.0.0.0$HSBCHK_Sprint_31::Malar::Internel Fix for GLOBALTA-4878 - KYC Tracking processing changes at UH level::17-Aug-2021::End

      --FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::End
      DBG('UH KYC :' || tUHKYCReceived);
      --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 :: Tanu Shree :: Starts
      --IF tUHKYCReceived = 0 THEN
      Dbg('tKYCTXN here '||tKYCTXN);
      IF tUHKYCReceived = 0 AND tKYCTXN = 0 THEN
      --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 :: Tanu Shree :: Ends
	  --FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::Start
        --tErrorCode   := 'E-NOUHKYC';
        --tErrorNumber := 26091;
        --tErrorMsg    := 'Unitholder is not KYC Compliant, Transaction cannot be Completed';
        --tErrorTable  := 'UNITHOLDERDETAILTBL';
        --tErrorProc   := 'spCompleteTransaction_h_Custom';
		tErrorCode   := 'E-NOUHKYC';
        tErrorNumber := 26091;
        tErrorMsg    := 'Unitholder is not KYC Compliant, Transaction cannot be Completed';
        tErrorTable  := 'KYCTRACKINGDETTBL_CUSTOM';
        tErrorProc   := 'spCompleteTransaction_h_Custom';
	  --FCIS_14.4.0.0.0$HSBCHK_Sprint_30::Deepthi Kamal::GLOBALTA-4878 - KYC Tracking processing changes at UH level::02-Aug-2021::End
        RAISE ContinueWithNextRec;
      END IF;
    
      ISDebug.Writeline('----All validations completed, before Savepoint-----');
    
      SAVEPOINT CompleteTxn;
      --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 :: Tanu Shree :: Starts
      IF tKYCTXN <> 0 THEN
        UPDATE   ConsolidatedTxnTbl
        SET   TXNCompleted       = 'Y',
            CompletionDate     = EachCompleteRec.CompletionDate,
            Mod_No             = Mod_No + 1
        WHERE   TransactionNumber   = EachCompleteRec.TransactionNumber;
      ELSE 
      --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 :: Tanu Shree :: Ends
        UPDATE ConsolidatedTxnTbl
        SET TXNCompleted   = 'Y',
          CompletionDate = EachCompleteRec.CompletionDate,
          Mod_No         = Mod_No + 1
          ,
          KYCRECEIVED = 1
        WHERE TransactionNumber = EachCompleteRec.TransactionNumber;
      --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Starts
      END IF;  
      --FCIS_12.4.0.0.0$HSBCUKTA_R6 :: Sprint20 UKTA-10355 :: 25-JUL-2019 ::  Tanu Shree :: Ends
      DBG('----After Update of cons tbl-----');
    
      IF NVL(IPCOMMITFLAG, '~') = '~' THEN
        COMMIT;
        DBG('----Commit of the txn for TxnComplete --------');
      END IF;
    
      DBG('----Checking for the linked transactions --------');
    
      --FCIS_12.1.0.0.0$HSBCHK_R1 :: Transaction Completion :: Salonee :: 03-Jun-2016   :: Start 
      --commenting the below code and written a new
      --Vazeem@HSBC FCIS6.3 UAT/332 Start(This auto confirmation is not required)
      /*
            FOR EACHLINKEDREDEMPTIONTXNS IN C_CONFREC(EACHCOMPLETEREC.TRANSACTIONNUMBER)
            LOOP
                BEGIN
            
                    IF (EACHLINKEDREDEMPTIONTXNS.TRANSACTIONNUMBER <> EACHLINKEDREDEMPTIONTXNS.LINKTRANSACTIONNUMBER) THEN
                        DBG ('to call spFMGConfirmRedemption');
                        DBG('EachLinkedRedemptionTxns.FundId ' || EACHLINKEDREDEMPTIONTXNS.FUNDID);
                        DBG('EachLinkedRedemptionTxns.UnitHolderId ' || EACHLINKEDREDEMPTIONTXNS.UNITHOLDERID);
                        DBG('EachLinkedRedemptionTxns.TransactionDate ' || EACHLINKEDREDEMPTIONTXNS.TRANSACTIONDATE);
                        DBG('ipAppDate ' || IPAPPDATE);
                        DBG('ipUserID ' || IPUSERID);
                        DBG('Comfirm flg ' || 1);
                        DBG('ipKeyString ' || IPKEYSTRING);
                        DBG('ipModuleID ' || IPMODULEID);
                        DBG('EachLinkedRedemptionTxns.TransactionNumber ' || EACHLINKEDREDEMPTIONTXNS.TRANSACTIONNUMBER);
                        SPFMGCONFIRMREDEMPTION
                                    ( EACHLINKEDREDEMPTIONTXNS.FUNDID
                                        ,EACHLINKEDREDEMPTIONTXNS.UNITHOLDERID
                                        ,EACHLINKEDREDEMPTIONTXNS.TRANSACTIONDATE
                                        ,IPAPPDATE
                                        ,IPUSERID
                                        
                                        
                                        ,1
                                        
                                        ,IPKEYSTRING
                                        ,IPMODULEID
                                        ,EACHLINKEDREDEMPTIONTXNS.TRANSACTIONNUMBER
                                        
                                        ,'N'
                                        
                                    );
                        DBG('AFter conf redemption');
                        SELECT ERRORCODE,DESCRIPTION INTO TERRORCODE,TERRORMSG FROM SPRESULTTBL WHERE KEYSTRING=IPKEYSTRING;
                        IF TERRORCODE <> 'I-SUCCESS' THEN
                            DBG('tErrorCode' || TERRORCODE);
                            DBG('tErrMsg' || TERRORMSG);
                        END IF;
            
                        IF NVL(IPCOMMITFLAG,'~') = '~' THEN
                            COMMIT;
                            DBG ('----Commit after spFmgConfirmRedemption --------');
                        END IF;
                        DBG('AFter conf redemption commit;');
                    END IF;
            
                END;
            END LOOP;
            */
			--Vazeem@HSBC FCIS6.3 UAT/332 End
			--Salonee @HSBC FCIS6.5 CRF2443 Transaction Activity Log Report 03-Oct-2011 Start
			DBG('Sal: SUBSTR(EachCompleteRec.TransactionNumber,1,2): ' || SUBSTR(EachCompleteRec.TransactionNumber, 1, 2));
			IF SUBSTR(EachCompleteRec.TransactionNumber, 1, 2) IN ('01', '02', '03', '05') THEN
				DBG('Inside spCompleteTransaction_h_Custom: Transaction Activity Log');
				pkgCalledFromStatus := 'COMPLETE';
				DBG('Sal: spCompleteTransaction_h_Custom: pkgCalledFromStatus: ' || pkgCalledFromStatus ||
					' and EachCompleteRec.TransactionNumber: ' || EachCompleteRec.TransactionNumber);
				--spInsertTxnStatus changed to spInsertTxnStatus_Custom
				spInsertTxnStatus_Custom(EachCompleteRec.TransactionNumber,
										 ipUserID,
										 ipModuleID,
										 pkgCalledFromStatus,
										 tErrorCode,
										 tErrorNumber,
										 tErrorMsg);
				DBG('Sal: spCompleteTransaction_h_Custom: tErrorCode: ' || tErrorCode || ' and tErrorNumber: ' || tErrorNumber || ' and tErrorMsg: ' ||
					tErrorMsg);
			END IF;
			--Salonee @HSBC FCIS6.5 CRF2443 Transaction Activity Log Report 03-Oct-2011 End
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: Transaction Completion :: Salonee :: 03-Jun-2016   :: End
		
		EXCEPTION
			WHEN ContinueWithNextRec THEN
				spLogTxnCompletionError;
			
			WHEN OTHERS THEN
				DBG('AFter conf redemption call exception ' || SQLERRM);
				tErrorCode   := 'E-SQLERR';
				tErrorNumber := 20058;
				tErrorMsg    := SubStr(SQLERRM, 1, 255);
				tErrorTable  := 'ConsolidatedTxnTbl';
				tErrorProc   := 'spCompleteTransaction_h_Custom';
				ROLLBACK TO CompleteTxn;
				spLogTxnCompletionError;
		END;
	END LOOP;

	DBG('----Before deleting form CompletionTxnTempTbl-----');

	DELETE FROM CompletionTxnTempTbl WHERE Keystring = ipKeystring;

	tRecCount := 0;

	SELECT COUNT(1)
	  INTO tRecCount
	  FROM CompletionTxnErrorLogTbl
	 WHERE KeyString = ipKeyString
	   AND ErrorCode <> 'I-SUCCESS';

	ISDebug.Writeline('----Error count from CompletionTxnErrorLogTbl-----' || tRecCount);

	IF tRecCount = 0 THEN
		tErrorMsg    := 'Completion activity got completed successfully for ALL Transactions';
		tErrorCode   := 'I-SUCCESS';
		tErrorNumber := 20056;
		tErrorTable  := 'ConsolidatedTxnTbl';
		tErrorProc   := 'spCompleteTransaction_h_Custom';
		spLogTxnCompletionError;
	ELSE
		tErrorMsg    := 'Completion activity failed for ' || tRecCount || ' Transactions';
		tErrorCode   := 'E-SQLERR';
		tErrorNumber := 20058;
	END IF;

	spInsertResulttbl('I-SUCCESS', NULL, tErrorMsg, 'spCompleteTransaction_h_Custom', ipKeyString, '0');
	IF NVL(ipCommitFlag, '~') = '~' THEN
		COMMIT;
	END IF;
	ISDebug.Writeline('----Success , returning from spCompleteTransaction_h_Custom -----');
	RETURN;
EXCEPTION
	WHEN NotToProceedErr THEN
		ISDebug.Writeline('----Error in NotToProceedErr -----');
		spRollBackCompletionTxn;
		spInsertResultTbl(tErrorCode, tErrorTable, tErrorMsg, 'spCompleteTransaction_h_Custom', ipKeystring, tErrorNumber);
		RETURN;
	WHEN OTHERS THEN
		ISDebug.Writeline('----Error in WHEN OTHERS -----' || SQLERRM);
		spRollBackCompletionTxn;
		spInsertResultTbl('I-FAIL', '', SUBSTR(SQLERRM, 1, 150), 'spCompleteTransaction_h_Custom', ipKeystring, '20043');
		RETURN;
END spCompleteTransaction_h_Custom;
/
