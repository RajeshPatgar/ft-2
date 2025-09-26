CREATE OR REPLACE PROCEDURE spReverseTxnsPost_h_Custom ( 	ipUserID            ConsolidatedTxnTbl.Maker_ID%TYPE,
															ipModuleID          ConsolidatedTxnTbl.ModuleID%TYPE,
															ipGenAuthTxn        VARCHAR2,
															ipKeyString         SPResultTbl.KeyString%TYPE,
															ipCommitFlag        VARCHAR2 := NULL,
															ipCalledFROM        VARCHAR2 := NULL,
															ipUpdFor      IN    VARCHAR2 := NULL) 
--RETURN BOOLEAN 
IS
													
tTransactionNumber     	ConsolidatedTxnTbl.TransactionNumber%TYPE;
ConsTxnRec              ConsolidatedTxnTbl_Custom%RowType;
tErrorCode          	SPResultTbl.ErrorCode%TYPE;
tErrorNumber        	SPResultTbl.ErrorNumber%TYPE;
tErrorMsg           	SPResultTbl.Description%TYPE;
tErrTable           	SPResultTbl.TableName%TYPE;
tParamText 				ParamsTbl.ParamText%TYPE;
tAppDate            	SysparamTbl.DateToday%TYPE;
tProcName           	ReverseTxnErrorLogTbl.SubRoutineName%TYPE;
tLogTxnNo       		ConsolidatedTxnTbl.TransactionNumber%TYPE;
tRevTxnNo       		ConsolidatedTxnTbl.TransactionNumber%TYPE;
ProcessingErr 			EXCEPTION;
CriticalErr 			EXCEPTION;
ContinueNext 			EXCEPTION;
tRevCnt					NUMBER;
pkgCalledFROMStatus		VARCHAR2(15):= 'REVERSE';
ConsNewTxnRecCustom 	ConsolidatedTxnTbl_Custom%RowType;
TxnNUMBERCustom 		ConsolidatedTxnTbl.TransactionNumber%TYPE;
tswifttxn				NUMBER(1) := 0;
tClrCount				NUMBER;
g_count					NUMBER;
--CHINMAYA :: GDTA-9208 :: 03-FEB-2025 :: START
tRevCode				BULKTXNIMPORTTBL.REVERSALCODE%TYPE;
P_SOURCE				BULKTXNIMPORTTBL.BULKCLIENTCODE%TYPE;
--CHINMAYA :: GDTA-9208 :: 03-FEB-2025 :: END

CURSOR c_UpdateConsTbl_Custom (ipTxnNUMBER ConsolidatedTxnTbl_Custom.TransactionNumber%TYPE) IS
	SELECT * 
	 FROM ConsolidatedTxnTbl_Custom
	WHERE TransactionNumber= ipTxnNUMBER;

CURSOR c_ReverseTxn_Custom IS
	SELECT * 
	 FROM ReverseTxnTempTbl_Custom 
	WHERE KeyString = ipKeyString and ReversetxnNUMBER Is Not Null;


CURSOR c_UpdateConsTbl (ipTxnNUMBER ConsolidatedTxnTbl.TransactionNumber%TYPE) IS
	SELECT *
 	 FROM ConsolidatedTxnTbl_Custom
  	WHERE TransactionNumber= ipTxnNUMBER;
 
 /*
 Function sfInsertConsolidatedTxn_Custom Return Boolean Is
 
 BEGIN
 dbg('Inside sfInsertConsolidatedTxn_Custom');
 Insert Into ConsolidatedTxnTbl_Custom
 (   
	TransactionNumber,
	CAMPAIGNCODE,
	ETFBUFFERPERCENT,
	MARKETDEVIATIONFLAG,
	PREFUNDINGAMOUNT ,
	PREFUNDINGAMTOVERRIDDEN,
	REFUNDAMOUNT,
	INTERNALREFCODE,
	NOTIONALTXN,
	DIVIDENDAMTMODE,
	DIVIDENDVALUE,
	KIIDCOMPLIANT
)
  Values
(
        TxnNUMBERCustom,
        ConsNewTxnRecCustom.CampaignCode,
        ConsNewTxnRecCustom.ETFBufferPercent,
        ConsNewTxnRecCustom.MarketDeviationFlag,
        ConsNewTxnRecCustom.PreFundingAmount,
        ConsNewTxnRecCustom.PreFundingAmtOverridden,
        ConsNewTxnRecCustom.ReFundAmount,
        ConsNewTxnRecCustom.InternalRefCode,
        ConsNewTxnRecCustom.NotionalTXN,
        ConsNewTxnRecCustom.DividendAmtMode,
        ConsNewTxnRecCustom.DividendValue,
        ConsNewTxnRecCustom.KiidCompliant
  );
  
  Return true;
    EXCEPTION
       When Others Then
       	Return False;
  End;
  */
       
PROCEDURE Dbg(p_msg VARCHAR2) IS
	l_Msg VARCHAR2(32767);
BEGIN
	l_Msg := 'spReverseTxnsPost_h_Custom ==>' || p_Msg;
	Debug.Pr_Debug('UT', l_Msg);
END Dbg;


PROCEDURE spLogError(p_keystring  spresulttbl.keystring%TYPE,
                     p_txnno      consolidatedtxntbl.TransactionNumber%TYPE) IS
	g_count NUMBER;
BEGIN
	Dbg('p_keystring***************>'|| p_keystring);
	Dbg('p_txnno*************>'|| p_txnno);
	Dbg('tErrorCode*****************>'|| tErrorCode);
	Dbg('tErrTable*******************>'|| tErrTable);
	Dbg('sfgeterrormessage(tErrorCode, tErrorMsg, null, ipuserid)*********>'|| sfgeterrormessage(tErrorCode, tErrorMsg, null, ipuserid));
	Dbg('tErrorNumber*******************>'|| tErrorNumber);
	Dbg('tProcName****************>'|| tProcName);
	Dbg('tAppDate*****************>'|| pkgGlobal.AppDate);
	Dbg('sfGetLocalTime(ipModuleID)*********************>'|| sfGetLocalTime(ipModuleID));

	INSERT INTO ReverseTxnErrorLogTbl
	  (KeyString,
	   TransactionNumber,
	   ErrorCode,
	   TableName,
	   ErrorDescription,
	   ErrorNumber,
	   SubRoutineName,
	   ProcessDate,
	   ServerDate)
	VALUES
		(p_keystring,
		 p_txnno,
		 tErrorCode,
		 tErrTable,
		 sfgeterrormessage(tErrorCode, tErrorMsg, null, ipuserid),
		 tErrorNumber,
		 tProcName,
		 pkgGlobal.AppDate,
		 sfGetLocalTime(ipModuleID));

	SELECT count(1) 
	 INTO g_count 
	 FROM ReverseTxnErrorLogTbl
	WHERE KeyString = p_keystring;
	dbg('No of rows inserted in ReverseTxnErrorLogTbl---->' ||g_count);
	IF NOT pkgExtAccountingInterface.sfinsertfinlog THEN
	  dbg('Finware Logging Failed :' || substr(sqlerrm, 1, 200));
	  NULL;
	END IF;

EXCEPTION
	When Others THEN
		dbg('Inside Others Of SPLOGERROR');
		Null;
END spLogError;
  

BEGIN-----------------------Main BEGIN----------------------------------------------
dbg('********************Inside SpReverseTransactionPostSql*****************************'); 
	FOR EachRec In c_ReverseTxn_Custom LOOP
		tClrCount := 0;
		tRevTxnNo := EachRec.ReversetxnNUMBER;
		BEGIN 
			SAVEPOINT ReverseTxn_Custom;
			IF c_UpdateConsTbl%IsOpen THEN
				Close c_UpdateConsTbl;
			END IF;
			dbg('Going to Fetch');
			OPEN c_UpdateConsTbl(EachRec.TransactionNumber);
			dbg('Fetching..');
			FETCH c_UpdateConsTbl
				INTO ConsTxnRec;

      IF c_UpdateConsTbl%NotFound THEN
        Close c_UpdateConsTbl;
        tErrorCode   := 'E-NOTFOUND';
        tErrorNumber := '20037';
        tErrorMsg    := 'Transaction Not found';
        tErrTable    := 'ConsolidatedTxnTbl_Custom';
        dbg('Raise Continue Next');
        Raise ContinueNext;
      END IF;
      dbg('ConsTxnRec.MarketDeviationFlag---------------------------------------------------->'||ConsTxnRec.MarketDeviationFlag);
      dbg('ConsTxnRec.ETFBufferPercent---------------------------------------------------->'||ConsTxnRec.ETFBufferPercent);
      dbg('Inserting in ConsolidatedTxnTbl_Custom');
      INSERT INTO ConsolidatedTxnTbl_Custom
                (   TransactionNumber,
                  CampaignCode,
                  EtfBufferPercent,
                  MarketDeviationFlag,
                  PreFundingAmount,
                  PreFundingAmtOverridden,
                  RefundAmount,
                  InternalRefCode,
                  NotionalTxn,
                  DividendAmtMode,
                  DividendValue,
                  --KiiDCompliant,
                  TobId,
                  SubscriptionTobid,
                  OverrideSwitchInPriceDate,
                  --FCIS_12.4.0.0.0$HSBCHK_R10.5 - Keerthi :: ASTRA Transaction Info :: Starts
                  --new fields added in custom tables were not added in this procedure
                  --hence, adding it as part of 10.5 release as we need to extract these fields in ASTRA Transaction Info
                  OverrideTxn,
                  OriginalTxnNumber,
                  GOFinFlag,
                  UnitType,
                  OldOrNewMoneyUnits,
                  UnitSettlementDate,
                  CommonDealingDate,
                  ManualInuputedTxn,
                  ProspectusDeliveryMethod,
                  TDCCOrderNumber,
                  ClientReferenceNo,
                  SpecialFXQuotedBy,
                  IncludeInFXReport,
                  CCConfirmationSentTo,
                  TeamCode,
                  BulkOrderIndicator,
                  SwitchInCommonReferenceNumber,
                  SwitchInClientRefNo,
                  SwitchInSpecialFXQuotedBy,
                  SwitchInIncludeInFXReport,
                  FundsCleared,
                  SwitchOutAgePref,
                  --FCIS_12.4.0.0.0$HSBCHK_R10.5 - Keerthi :: ASTRA Transaction Info :: Ends
				  --FCIS_14.4.0.0.0$HSBCMINT :: Sprint3.5 :: GLOBALTA-3599 :: Manish Agrawal :: 31-Aug-2021 :: Starts
				  LOTNUMBER,
				  NEWLOTNUMBER,
				  OUTLOTNUMBER,
				  G1UNITS,
				  G2UNITS,
				  ROUNDINGPOLICY,
				  UNITSMULTIPLEOF,
				  ORIGINALAMTAPPLIED,
				  EARLYSETLMNTTRADE,
				  UNDERPAYMENTAMOUNT,
				  RENUNCIATION,
				  DECISIONMAKER,
				  SPECIALPRICE,
				  SPECIALPRICEAPPL,
				  SPECIALPRICEINMINORCCY,
				  PRDTSWITCHREFNUMBER,
				  MOD_NO,
				  CDSCOPTION,
				  OVERPAYMENTAMOUNT,
				  ROAAMOUNT,
				  --FCIS_14.4.0.0.0$HSBCMINT :: Sprint3.5 :: GLOBALTA-3599 :: Manish Agrawal :: 31-Aug-2021 :: Ends
                  CLASSIFY_INFLOW_MONEY--Maha
                )
              VALUES (
                  tRevTxnNo,
                  ConsTxnRec.CampaignCode,
                  ConsTxnRec.ETFBufferPercent,
                  ConsTxnRec.MarketDeviationFlag,
                  ConsTxnRec.PreFundingAmount,
                  ConsTxnRec.PreFundingAmtOverridden,
                  ConsTxnRec.RefundAmount,
                  ConsTxnRec.InternalRefCode,
                  ConsTxnRec.NotionalTxn,
                  ConsTxnRec.DividendAmtMode,
                  ConsTxnRec.DividendValue,
                  --ConsTxnRec.KiidCompliant,
                  ConsTxnRec.TobId,
                  ConsTxnRec.SubscriptionTobid,
                  ConsTxnRec.OverrideSwitchInPriceDate,
                  --FCIS_12.4.0.0.0$HSBCHK_R10.5 - Keerthi :: ASTRA Transaction Info :: Starts
                  --new fields added in custom tables were not added in this procedure
                  --hence, adding it as part of 10.5 release as we need to extract these fields in ASTRA Transaction Info
                  ConsTxnRec.OverrideTxn,
                  ConsTxnRec.OriginalTxnNumber,
                  ConsTxnRec.GOFinFlag,
                  ConsTxnRec.UnitType,
                  ConsTxnRec.OldOrNewMoneyUnits,
                  ConsTxnRec.UnitSettlementDate,
                  ConsTxnRec.CommonDealingDate,
                  ConsTxnRec.ManualInuputedTxn,
                  ConsTxnRec.ProspectusDeliveryMethod,
                  ConsTxnRec.TDCCOrderNumber,
                  ConsTxnRec.ClientReferenceNo,
                  ConsTxnRec.SpecialFXQuotedBy,
                  ConsTxnRec.IncludeInFXReport,
                  ConsTxnRec.CCConfirmationSentTo,
                  ConsTxnRec.TeamCode,
                  ConsTxnRec.BulkOrderIndicator,
                  ConsTxnRec.SwitchInCommonReferenceNumber,
                  ConsTxnRec.SwitchInClientRefNo,
                  ConsTxnRec.SwitchInSpecialFXQuotedBy,
                  ConsTxnRec.SwitchInIncludeInFXReport,
                  ConsTxnRec.FundsCleared,
                  ConsTxnRec.SwitchOutAgePref,
                  --FCIS_12.4.0.0.0$HSBCHK_R10.5 - Keerthi :: ASTRA Transaction Info :: Ends
				  --FCIS_14.4.0.0.0$HSBCMINT :: Sprint3.5 :: GLOBALTA-3599 :: Manish Agrawal :: 31-Aug-2021 :: Starts
				  ConsTxnRec.LOTNUMBER,
				  ConsTxnRec.NEWLOTNUMBER,
				  ConsTxnRec.OUTLOTNUMBER,
				  ConsTxnRec.G1UNITS,
				  ConsTxnRec.G2UNITS,
				  ConsTxnRec.ROUNDINGPOLICY,
				  ConsTxnRec.UNITSMULTIPLEOF,
				  ConsTxnRec.ORIGINALAMTAPPLIED,
				  ConsTxnRec.EARLYSETLMNTTRADE,
				  ConsTxnRec.UNDERPAYMENTAMOUNT,
				  ConsTxnRec.RENUNCIATION,
				  ConsTxnRec.DECISIONMAKER,
				  ConsTxnRec.SPECIALPRICE,
				  ConsTxnRec.SPECIALPRICEAPPL,
				  ConsTxnRec.SPECIALPRICEINMINORCCY,
				  ConsTxnRec.PRDTSWITCHREFNUMBER,
				  ConsTxnRec.MOD_NO,
				  ConsTxnRec.CDSCOPTION,
				  ConsTxnRec.OVERPAYMENTAMOUNT,
				  ConsTxnRec.ROAAMOUNT,
				  --FCIS_14.4.0.0.0$HSBCMINT :: Sprint3.5 :: GLOBALTA-3599 :: Manish Agrawal :: 31-Aug-2021 :: Ends
                  ConsTxnRec.CLASSIFY_INFLOW_MONEY --Maha
                );
      Dbg('Insert Complete');
      Dbg('EachRec.TransactionNumber----->'||EachRec.TransactionNumber);
      --Tarun@HSBC UAT/402 Changes 14-Aug-2018 Start
      For r In (SELECT SysReferenceNumber FROM TxnSettlementTbl WHERE TransactionNumber=tRevTxnNo) Loop
      --Tarun@HSBC UAT/402 Changes 14-Aug-2018 End
      INSERT INTO TxnSettlementTbl_Custom(  TransactionNumber,
                          ProductID,
                          PolicyNumber,
                          SysReferenceNumber,
                          DueDateOverriden,
                          DoNotIncludeInCf,
                          --FCIS_12.4.0.0.0$HSBCHK_R10.5 - Keerthi :: ASTRA Transaction Info :: Starts
                          --new fields added in custom tables were not added in this procedure
                          --hence, adding it as part of 10.5 release as we need to extract these fields in ASTRA Transaction Info
                          BankChargeByFM,
                          RemitAdviceCreateDate,
                          RemitAdviceValueDate,
                          VoucherNumber,
                          BankRefNumber
                          --FCIS_12.4.0.0.0$HSBCHK_R10.5 - Keerthi :: ASTRA Transaction Info :: Ends
                        )
        SELECT  tRevTxnNo,
            b.Productid,
            b.PolicyNumber,
            --Tarun@HSBC UAT/402 Changes 14-Aug-2018 Start
            --(SELECT SysReferenceNumber FROM TxnSettlementTbl WHERE TransactionNumber=tRevTxnNo),
            r.SysReferenceNumber,
            --Tarun@HSBC UAT/402 Changes 14-Aug-2018 End
            c.DueDateOverriden,
            c.DoNotIncludeInCf,
            --FCIS_12.4.0.0.0$HSBCHK_R10.5 - Keerthi :: ASTRA Transaction Info :: Starts
            --new fields added in custom tables were not added in this procedure
            --hence, adding it as part of 10.5 release as we need to extract these fields in ASTRA Transaction Info
            c.BankChargeByFM,
            c.RemitAdviceCreateDate,
            c.RemitAdviceValueDate,
            c.VoucherNumber,
            c.BankRefNumber
            --FCIS_12.4.0.0.0$HSBCHK_R10.5 - Keerthi :: ASTRA Transaction Info :: Ends
         FROM    TxnSettlementTbl b,TxnSettlementTbl_Custom c
        WHERE b.TransactionNumber=EachRec.TransactionNumber
         --Tarun@HSBC UAT/402 Changes 14-Aug-2018 Start
         --AND   b.TransactionNumber= c.TransactionNumber;
         AND   b.TransactionNumber= c.TransactionNumber
         AND  ROWNUM < 2
         ;

			   End Loop;
			   --Tarun@HSBC UAT/402 Changes 14-Aug-2018 End
			   --AND	b.Auth_Stat = 'A'
		--Sanjay@HSBC JUAT TAO ::GDTA-9208, GDTA-9213 and UK GDTA-7555::09-Jan-2025 Starts
		Dbg('Before updating TXNINTERMEDIARYTBL');
		UPDATE TXNINTERMEDIARYTBL A
		   SET A.Auth_Stat = 'A'
		 WHERE EXISTS (SELECT 1
				  FROM ConsolidatedTxnTbl B
				 WHERE A.TransactionNumber = B.TransactionNumber
				   AND B.Auth_Stat = 'A')
		AND A.TransactionNumber = tRevTxnNo
		AND A.Auth_Stat = 'U'
		;
		Dbg(SQL%ROWCOUNT ||' rows updated in TXNINTERMEDIARYTBL for Transaction: '||tRevTxnNo);
		--Sanjay@HSBC JUAT TAO ::GDTA-9208, GDTA-9213 and UK GDTA-7555::09-Jan-2025 Ends
		--CHINMAYA :: GDTA-9208 :: 03-FEB-2025 :: START
		BEGIN
			tRevCode := NULL;
			P_SOURCE := NULL;
			
			SELECT B.REVERSALCODE, B.BULKCLIENTCODE 
			INTO tRevCode, P_SOURCE 
			FROM BULKTXNIMPORTTBL B 
			WHERE B.TRANSACTIONNUMBER = EachRec.TransactionNumber;

			DBG('REV CODE: '||tRevCode);
			DBG('BULK CC: '||P_SOURCE);
		
			
			IF NVL(P_SOURCE,'#') = 'FCC' AND tRevCode IS NOT NULL THEN
				UPDATE CONSOLIDATEDTXNTBL C
				SET C.REVERSALCODE = tRevCode
				WHERE C.TRANSACTIONNUMBER = tRevTxnNo
				AND C.REVERSALCODE IS NULL
				;
				DBG('Rowcount OF CONSOLIDATEDTXNTBL UPDATE: '||SQL%ROWCOUNT);
			END IF;
		EXCEPTION
			WHEN NO_DATA_FOUND THEN
				Dbg('NO DATA FOUND');	
			WHEN OTHERS THEN
				dbg('IN OTHERS...' || sqlerrm);
		END;
		--CHINMAYA :: GDTA-9208 :: 03-FEB-2025 :: END
			SELECT count(1) 
			 INTO g_count 
			 FROM TxnSettlementTbl_Custom
			WHERE TransactionNumber= tRevTxnNo;
			Dbg('No of rows inserted in TxnSettlementTbl_Custom---->' ||g_count);
			Dbg('tRevTxnNo--->'||tRevTxnNo);

			SELECT count(*) 
			 INTO tClrCount 
			 FROM clearingtbl 
			WHERE TransactionNumber= tRevTxnNo;
			Dbg('tClrCount------>'||tClrCount);
			IF tClrCount != 0 Then
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT2 R1 :: #52 :: Javeed ::08-Aug-2016 Start
				--INSERT INTO Clearingtbl_Custom VALUES(tRevTxnNo,EachRec.ReversalCode);
				----R4--<PRANATH>--
				INSERT INTO Clearingtbl_Custom(TRANSACTIONNUMBER,REVERSALCODE) VALUES(tRevTxnNo,EachRec.ReversalCode);		---R4----<PRANATH>----
				--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT2 R1 :: #52 :: Javeed ::08-Aug-2016 End
			END IF;

			BEGIN
				SELECT 1
				 INTO tSwiftTxn
				 FROM Paramstbl b
				WHERE b.Paramcode = 'COMMUNICATIONMODE'			
				 AND b.Paramvalue = EachRec.CommunicationMode
				 AND b.Paramlanguage = (SELECT Languagecode 
										 FROM LangSupporttbl 
										WHERE Defaultlang = 1)
				 AND	Upper(b.Paramtext) like 'SWIFT%';
			EXCEPTION
					When Others Then
						tSwiftTxn := 0;
			END;
			dbg('communication Mode : ' || EachRec.CommunicationMode || '~' ||ipUpdFor);

			IF NVL(tSWIFTTXN, 0) = 1 And NVL(ipUpdFor, '~') <> 'SW' THEN
			  IF Not pkgSwiftGenUtils.sfUpdateSwiftLogTbl(tRevTxnNo
														  ,'R'
														  ,EachRec.TransactionNumber
														  ) THEN
				Raise ContinueNext;
			  END IF;
			END IF;

			Dbg ('Sal: EachRec.TransactionType: ' || EachRec.TransactionType);
			IF EachRec.TransactionType IN ('01','02','03','05') THEN
				Dbg('Inside spReverseTransaction post custom: Transaction Activity Log');
				pkgCalledFROMStatus	:= 'REVERSE';
				spInsertTxnStatus_Custom(	--tRevTxnNo,--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: #681 :: Ajay Varma R :: 22-June-2016
											EachRec.TransactionNumber,--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: #681 :: Ajay Varma R :: 22-June-2016
											ipUserID,
											ipModuleID,
											pkgCalledFROMStatus,
											tErrorCode,
											tErrorNumber,
											tErrorMsg
										);
				 Dbg ('Sal: spReverseTransaction: tErrorCode: ' || tErrorCode || ' and tErrorNumber: ' || tErrorNumber || ' and tErrorMsg: ' || tErrorMsg);
			END IF;
		EXCEPTION
			WHEN ContinueNext THEN
				dbg('In ContinueNext');
				dbg('Keystring----->'||ipKeyString);
				dbg('tLogTxnNo---->'||tLogTxnNo);
				RollBack to ReverseTxn_Custom;
				DELETE FROM ReverseTxnTempTbl 
				 WHERE KeyString = ipKeyString 
				  AND TransactionNumber=tRevTxnNo; 
				spLogError(ipKeyString,tLogTxnNo);
			WHEN Others THEN
				dbg('In When Others');
				dbg('SQLERRM:'||SQLERRM);
				RollBack to ReverseTxn_Custom;
				DELETE FROM ReverseTxnTempTbl 
				 WHERE KeyString = ipKeyString 
				  AND TransactionNumber=tRevTxnNo;
				spLogError(ipKeyString,tLogTxnNo);
		END;
	END LOOP;	
	DELETE FROM ReverseTxnTempTbl_Custom WHERE KeyString = ipKeyString ;	
	dbg('***************spReverseTransactions_PostCustom END***************************');	
RETURN;
End spReverseTxnsPost_h_Custom;
/