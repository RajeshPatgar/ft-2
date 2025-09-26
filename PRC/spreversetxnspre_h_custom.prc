CREATE OR REPLACE PROCEDURE spReverseTxnsPre_h_Custom
(
 ipUserID           ConsolidatedTxnTbl.Maker_ID%Type,
 ipModuleID         ConsolidatedTxnTbl.ModuleID%Type,
 ipGenAuthTxn       VARCHAR2,
 ipKeyString        SPResultTbl.KeyString%Type,
 ipCommitFlag       VARCHAR2 := NULL,
 ipCalledFrom       VARCHAR2 := NULL,
 ipUpdFor      	IN	VARCHAR2 := null
)
IS
/***************************************************************************
** Package Name         : spReverseTxnsPre_h_Custom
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
**  Copyright © 1995 - 2017 by
**  Oracle Financial Services Software Limited.
**
**  Last Modified By        :
**  Last Modified On        :
**  Last Modified Reason    :
**
**********************************************************************************************/
tCommunicationMode		ReverseTxnTempTbl_Custom.CommunicationMode%Type;
tTransactionType        ReverseTxnTempTbl_Custom.TransactionNumber%Type;
tErrorCode          	SPResultTbl.ErrorCode%Type;
tErrorNumber        	SPResultTbl.ErrorNumber%Type;
tErrorMsg           	SPResultTbl.Description%Type;
tErrTable           	SPResultTbl.TableName%Type;
tParamText 				ParamsTbl.ParamText%Type;
tAppDate            	SysparamTbl.DateToday%Type;
tProcName           	ReverseTxnErrorLogTbl.SubRoutineName%Type;
tLogTxnNo       		ConsolidatedTxnTbl.TransactionNumber%Type;
tTemp					Number;
tTransactionNumber      ConsolidatedTxnTbl.TransactionNumber%Type;
p_Function_Id 			VARCHAR2(10); --FCIS_12.0.4_GLOBAL_ORDER Changes
p_Source 				VARCHAR2(10); --FCIS_12.0.4_GLOBAL_ORDER Changes
opError 				spResultTbl%rowtype;
tThresholdSpecIFic		clientctrytbl.functionapplicable%type;
OpValid					BOOLEAN;
OpRESTRICTIONCOUNT		FundFamilyDefredTbl_Custom.RestrictionCount%Type;
OpTotalOutFlow			FundFamilyDefredTbl_Custom.SumOutFlow%Type;
OpFamilyID				FundFamilyDefredTbl_Custom.FamilyID%Type;
OpPRICERESTRICTION		FundFamilyDefredTbl_Custom.PriceRestriction%Type;
ProcessingErr 			Exception;
CriticalErr 			Exception;
ContinueNext 			Exception;
tAFSSpecIFic            Clientctrytbl.functionapplicable%type;
ConsTxnRec          	ConsolidatedTxnTbl%RowType;
vDistribInstln          Moduleprofilesyn.Installtype%Type;
vTxnCount               Integer;
--<<FCIS 6.1 9NT331 :: HDFC/PWT/V 8 :: Suganya :: 24-Aug-2005 :: Start>>
tREVFUTURETXN     Number;
opTransactionDate Date;
--<<FCIS 6.1 9NT331 :: HDFC/PWT/V 8 :: Suganya :: 24-Aug-2005 :: End>>
--FCIS_12.4.0.0.0$HSBCHK_R6  ::GO  :: Manisha :: 02-Jan-2018 :: Start
tRevSubTxnNumPS		NUMBER := 0;
tSubTransactionNumber ConsolidatedTxnTbl.TransactionNumber%Type;
tSubReferenceNumber ConsolidatedTxnTbl.ReferenceNumber%Type;
tSubFundID ConsolidatedTxnTbl.Fundid%Type;
tCount NUMBER := 0;
tTxnType	consolidatedtxntbl.TransactionType%TYPE;
tCommondealingdate	VARCHAR2(1); --consolidatedtxntbl_custom.Commondealingdate%TYPE;
tallotedflag	consolidatedtxntbl.allotedflag%TYPE;	
--FCIS_12.4.0.0.0$HSBCHK_R6  ::GO  :: Manisha :: 02-Jan-2018 :: End
--MohanMedasani@UAT/858 Changes 27-DEC-19 Starts
tReversalCode		Reversetxntemptbl_Custom.Reversalcode%Type;
--MohanMedasani@UAT/858 Changes 27-DEC-19 End
CURSOR c_UpdateConsTbl (ipTxnNumber ConsolidatedTxnTbl.TransactionNumber%Type)
IS
SELECT * From ConsolidatedTxnTbl
WHERE TransactionNumber = ipTxnNumber;

CURSOR C_ChkFmAllowToRev_Custom(pModuleId Fcisschemalinktbl.Moduleid%Type)
IS
SELECT b.ParamText FROM Fcisschemalinktbl a, Paramstbl b
WHERE  a.Installationid 	= 	b.Paramvalue
AND    a.installationtype	=	'M'
AND    a.Moduleid			=	pModuleId
AND    b.Paramcode 			= 	'TXNRELAXATIONFORREVERSAL';

CURSOR c_ReverseTxn_Custom
IS
SELECT * From ReverseTxnTempTbl WHERE KeyString = ipKeyString;

PROCEDURE Dbg(p_msg VARCHAR2) IS
    l_Msg VARCHAR2(32767);
BEGIN
l_Msg := 'spReverseTxnsPre_h_Custom ==>' || p_Msg;
Debug.Pr_Debug('UT', l_Msg);
END Dbg;

PROCEDURE spRollBack
IS
BEGIN
	DELETE FROM ReverseTxnTempTbl WHERE Keystring = ipKeyString;
END;

PROCEDURE spLogError(p_keystring  spresulttbl.keystring%type,
                     p_txnno      consolidatedtxntbl.transactionnumber%type)
IS
  g_count NUMBER;
BEGIN
	Dbg('Inserting in ReverseTxnErrorLogTbl');
	Dbg('p_keystring----->'|| p_keystring);
	Dbg('p_txnno---->'|| p_txnno);
	Dbg('tErrorCode---->'|| tErrorCode);
	Dbg('tErrTable---->'|| tErrTable);
	Dbg('sfgeterrormessage(tErrorCode, tErrorMsg, null, ipuserid)--->'|| sfgeterrormessage(tErrorCode, tErrorMsg, null, ipuserid));
	Dbg('tErrorNumber--->'|| tErrorNumber);
	Dbg('tProcName---->'|| tProcName);
	Dbg('tAppDate------>'|| pkgGlobal.AppDate);
	Dbg('sfGetLocalTime(ipModuleID)------>'|| sfGetLocalTime(ipModuleID));
	Dbg('p_Source---------------->'||p_Source);
	Dbg('p_Function_Id------------>'||p_Function_Id);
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

	SELECT count(1) Into g_count FROM ReverseTxnErrorLogTbl
	WHERE KeyString = p_keystring;
	dbg('No of rows inserted in ReverseTxnErrorLogTbl---->' ||g_count);
	IF not pkgExtAccountingInterface.sfinsertfinlog THEN
	  dbg('FINWARE LOGGING FAILED :' || substr(sqlerrm, 1, 200));
	  Null;
	END IF;
EXCEPTION
When Others THEN
  dbg('inside others of SplogError');
  Null;
END spLogError;

PROCEDURE spLogwarnings
IS
BEGIN
    INSERT INTO ReverseTxnwarningsTbl_Custom (KeyString,TransactionNumber,ErrorCode,TableName,ErrorDescription,ErrorNumber,
                SubRoutineName,ProcessDate,ServerDate,ERRORSEVERITY)
    VALUES (ipKeyString,
            tLogTxnNo,
            tErrorCode,
            tErrTable,
            sfgeterrormessage(tErrorCode, tErrorMsg, null, ipuserid),
            tErrorNumber,
            tProcName,
            tAppDate,
            sfGetLocalTime(ipModuleID),'W');

    IF NOT pkgExtAccountingInterface.sfinsertfinlog THEN
        ISDebug.Writeline('FINWARE LOGGING FAILED :'||substr(sqlerrm,1,200));
        NULL;
    END IF;

    IF NVL(ipCommitFlag,'~') = '~' THEN
        Commit;
    END IF;

EXCEPTION
    When Others THEN
        dbg('INSIDE OTHERS OF SPLOGERROR');
        NULL;
END;
--Manisha GO Start
PROCEDURE spValReverseTransaction (ipTransactionNumber IN ConsolidatedTxnTbl.TransactionNumber%TYPE
,ipReferenceNumber IN ConsolidatedTxnTbl.ReferenceNumber%TYPE
,ipFundID	   IN ConsolidatedTxnTbl.FundID%TYPE
,opErrorCode       OUT SPResultTbl.ErrorCode%Type
)
IS
intCount NUMBER := 0;
tGOStatus GOTRADINGTBL_CUSTOM.GOSTATUS%TYPE;


tRedLeg	ConsolidatedTxnTbl%ROWTYPE;
tSubCount NUMBER := 0;


BEGIN
	Dbg('in spValReverseTransaction ' || tRevSubTxnNumPS);
	Dbg('Txn No : ' || ipTransactionNumber);
	Dbg('Ref No : ' || ipReferenceNumber);
	Dbg('Fund ID : ' || ipFundID);


	SELECT 	COUNT(*)
	INTO 	intCount
	FROM 	Goswiftjobchktbl_Custom
	-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Starts
	--WHERE 	LEGALENTITY IN (SELECT LEGALENTITY FROM FUNDDEMOGRAPHICSTBL WHERE FUNDID = ConsTxnRec.FundID  AND LATESTRULE <> 0 AND AUTH_STAT = 'A');
	WHERE MANAGEMENTCOMPANY IN (
			SELECT fc.MANAGEMENTCOMPANY 
			FROM FUNDDEMOGRAPHICSTBL fd, FundCustomInfoTbl_Custom fc 
			WHERE fd.FUNDID = ConsTxnRec.FundID  
			AND fd.LATESTRULE <> 0 
			AND fd.AUTH_STAT = 'A' 
			AND fd.fundid=fc.fundid 
			AND fd.RuleEffectivedate=fc.RuleEffectivedate);
	-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Ends

	dbg('1 mjr '|| tCount);
	Dbg('int Count : ' || intCount);

	IF intCount <> 0 THEN
		tErrorCode    := 'E-GOPROCESSING';
		tErrorNumber  := 24648;
		tErrorMsg  := 'GO Consolidation processing /Swift Order sending is running . Transaction cannot be Edited/Amended/Deleted/Reversed.';
		opErrorCode := tErrorCode;
		raise ContinueNext;
	ELSE
		-- Dont allow Reversal if Transaction is Sent in GO and it is not alloted
		SELECT 	COUNT(1) --Manish JFAM8.2 Live/1645
		INTO 	intCount
		FROM 	GOTRADINGTBL_Custom
		WHERE 	GONUMBER in ( 	SELECT 	GONUMBER
					FROM 	GOTRADINGDETAILTBL_Custom
					WHERE 	TransactionNumber = ipTransactionNumber
					AND NOT EXISTS (SELECT 1 FROM ConsolidatedTxnTbl WHERE TransactionNumber = ipTransactionNumber  AND AllotedFlag = 'Y')
					)
		AND GOSTATUS = 'S';

		Dbg('Sent Case..' || intCount);
		IF intCount<> 0 THEN
			IF tRevSubTxnNumPS <> 0 THEN
				tErrTable := 'spSettlementExtact';
				tErrorCode    := 'E-SWINTXNSWIFTSENT';
				tErrorNumber := 24648;
				tErrorMsg := 'Switch In Transaction is included in GO and Swift Order sent. Cannot Reverse till allocation.';
				opErrorCode := tErrorCode;
				raise ContinueNext;
			ELSE
				tErrTable := 'spSettlementExtact';
				tErrorCode    := 'E-TXNINGOSWIFTSENT';
				tErrorNumber := 24648;
				tErrorMsg := 'Transaction included in GO and Swift Order sent. Cannot Modify/Reverse till allocation.';
				opErrorCode := tErrorCode;
				raise ContinueNext;
			END IF;
		END IF;

		-- Dont allow Reversal if Transaction is already sent to GO
		SELECT 	COUNT(1) --Manish JFAM8.2 Live/1645
		INTO 	intCount
		FROM 	GOTRADINGTBL_Custom
		WHERE 	GONUMBER in ( 	SELECT 	GONUMBER
					FROM 	GOTRADINGDETAILTBL_Custom
					WHERE 	TransactionNumber = ipTransactionNumber
					AND NOT EXISTS (SELECT 1 FROM ConsolidatedTxnTbl WHERE TransactionNumber = ipTransactionNumber  AND AllotedFlag = 'Y')
				)
		AND 	GOSTATUS = 'P';

		Dbg('PACK Case..' || intCount);
		IF intCount<> 0 THEN
			IF tRevSubTxnNumPS <> 0 THEN
				tErrTable := 'spSettlementExtact';
				tErrorCode    := 'E-SWINTXNINPACKSTAT';
				tErrorNumber := 24648;
				tErrorMsg := 'GO Swift Order sent and PACK acknowledgment received for Switch In Transaction.Cannot Reverse till allocation.';
				opErrorCode := tErrorCode;
				raise ContinueNext;
			ELSE
				tErrTable := 'spSettlementExtact';
				tErrorCode    := 'E-TXNINPACKSTATUS';
				tErrorNumber  := 24648;
				tErrorMsg := 'GO Swift Order sent and PACK acknowledgment received. Cannot Modify/Reverse till allocation.';
				opErrorCode := tErrorCode;
				raise ContinueNext;
			END IF;
		END IF;

		-- Dont allow Reversal if Transaction is timed-out
		SELECT 	COUNT(1) --Manish JFAM8.2 Live/1645
		INTO 	intCount
		FROM 	GOTRADINGTBL_Custom
		WHERE 	GONUMBER in ( 	SELECT 	GONUMBER
					FROM 	GOTRADINGDETAILTBL_Custom
					WHERE 	TransactionNumber = ipTransactionNumber
					AND NOT EXISTS (SELECT 1 FROM ConsolidatedTxnTbl WHERE TransactionNumber = ipTransactionNumber  AND AllotedFlag = 'Y')
				)
		AND 	GOSTATUS = 'T';
		Dbg('timeout intCount '||intCount);
		IF intCount<> 0 THEN
			IF tRevSubTxnNumPS <> 0 THEN
			Dbg('spValReverseTransaction tErrorCode 1'||tErrorCode);
				tErrTable := 'spSettlementExtact';
				tErrorCode    := 'E-SWINTXNSFTTIMEOUT';
				tErrorNumber := 24648;
				tErrorMsg := 'GO Swift Order sent and Time out occurred for Switch In Transaction.Cannot Reverse till allocation.';
				opErrorCode := tErrorCode;
				raise ContinueNext;
			ELSE
				Dbg('spValReverseTransaction tErrorCode 2'||tErrorCode);
				tErrTable := 'spSettlementExtact';
				tErrorCode    := 'E-TXNSWIFTTIMEOUT';
				tErrorNumber  := 24648;
				tErrorMsg  := 'GO Swift Order sent and Time out occurred. Cannot Modify/Reverse till allocation.';
				opErrorCode := tErrorCode;
				raise ContinueNext;
			END IF;
		END IF;

		-- Praveen UAT/274 - 11-Mar-2016 - Start
		-- Dont allow Reversal of Common Dealing Date Switch if Switch-In Leg is not alloted and Switch-Out is part of GO
		Dbg('274 ipTransactionNumber..' || ipTransactionNumber);
		BEGIN
			
			SELECT  c.transactiontype /*, cc.commondealingdate*/,c.allotedflag 
			into tTxnType,/*tCommondealingdate,*/tallotedflag
			FROM ConsolidatedTxnTbl c,CONSOLIDATEDTXNTBL_CUSTOM cc
			WHERE c.TransactionNumber = ipTransactionNumber
			AND c.TransactionNumber = Cc.TransactionNumber;
			tSubCount := 0;
			IF tTxnType = '03' AND Nvl(tCommondealingdate, 'N') = 'Y' AND Nvl(tallotedflag, 'N') = 'Y' THEN
				BEGIN
					SELECT  COUNT(1)
					 INTO   tSubCount
					 FROM 	GOTRADINGTBL_Custom A
					WHERE 	GONUMBER in ( 	SELECT 	GONUMBER
											  FROM 	GOTRADINGDETAILTBL_Custom B
											WHERE 	B.GONUMBER = A.GONUMBER
											AND B.TransactionNumber = ipTransactionNumber
										)
					AND A.GOSTATUS NOT IN ('G', 'I', 'N')
					AND A.GOTYPE = 'T'
					AND NOT EXISTS
					(
						SELECT 1 FROM CONSOLIDATEDTXNTBL WHERE ReferenceNumber = tRedLeg.TransactionNumber AND TransactionType = '02' AND AllotedFlag = 'Y'
					);
				EXCEPTION
				WHEN OTHERS THEN
					--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: Start
					--NULL;
					Dbg('Error is '||SQLERRM);
					--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: End
				END;
			Dbg('274 tSubCount..' || tSubCount);
			END IF;
		EXCEPTION
		WHEN OTHERS THEN
			--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: Start
			--NULL;
			Dbg('Error is '||SQLERRM);
			--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: End
		END;
		Dbg('274 tSubCount..' || tSubCount);

		IF tSubCount > 0 THEN
			tErrTable := 'spSettlementExtact';
			tErrorCode := 'E-SWINTXNNOTALLOTED';
			tErrorNumber := 24648;
			tErrorMsg := 'SICAV-SICAV Switch - Switch-IN Transaction is not alloted. Cannot Reverse till allocation.';
			opErrorCode := tErrorCode;
			raise ContinueNext;
		END IF;
		-- Praveen UAT/274 - 11-Mar-2016 - End

		/*SELECT 	COUNT(*)
		INTO 	intCount*/
		BEGIN
			SELECT 	COUNT(1),GOSTATUS --Manish JFAM8.2 Live/1645
			INTO 	intCount,tGOSTATUS
			FROM 	GOTRADINGTBL_Custom
			WHERE 	GONUMBER in ( 	SELECT 	GONUMBER
						FROM 	GOTRADINGDETAILTBL_Custom
						WHERE 	TransactionNumber = ipTransactionNumber
						)
			AND GOSTATUS IN ('G','I','N')
			GROUP BY GOSTATUS;
		EXCEPTION
		WHEN No_Data_Found THEN
			intCount := 0;
			tGostatus := NULL;
		WHEN OTHERS THEN
			intCount := 0;
			tGostatus := NULL;
		END;


		UPDATE 	GOTRADINGTBL_CUSTOM
			SET 	GOSTATUS = 'I',
				REMARKS = 'Transactions have been Edited/Amended/Deleted/Reversed.'
			WHERE 	GONUMBER IN (SELECT GONUMBER
					 FROM 	GOTRADINGDETAILTBL_CUSTOM
					 WHERE 	TransactionNumber = ipTransactionNumber
					)
			AND GOSTATUS = 'G';

			UPDATE 	GOTRADINGDETAILTBL_CUSTOM
			SET 	REMARKS = 'Transaction is Reversed.'
			WHERE 	TransactionNumber =ipTransactionNumber;
	END IF;

EXCEPTION
    WHEN OTHERS THEN
        Dbg('INSIDE OTHERS OF spValReverseTransaction ' || SQLERRM);
END ;

BEGIN
	dbg('***************spReverseTransactions_Custom***************************');
	tLogTxnNo := NULL;
	spCmnCheckClientCtry('AFSSPECIFIC',tAFSSpecIFic,pkgGlobal.ModuleId);
	FOR EachRec In c_ReverseTxn_Custom LOOP
		BEGIN
			SAVEPOINT ReverseTxn_Custom;
			tTemp := 0;
			tLogTxnNo := EachRec.TransactionNumber;--nagaraju b on 12_Apr_2016

			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: 1221 :: Ajay Varma R :: 13-July-2016 :: Start
			--In case of Swift the ReversalCode = 'EX' always as part of fix UAT/2510
			If EachRec.ReversalCode Is Null and ipUpdFor = 'SW' Then
				EachRec.ReversalCode := 'EX';
			End If;
					
			--Moved this portion from Down as it was required
			IF EachRec.ReversalCode='SP' THEN
				UPDATE ReverseTxnTempTbl
				SET ReversalCode ='4011'
				WHERE KeyString = ipKeyString;
				EachRec.ReversalCode := '4011';--FCIS_12.3.0.0.0$HSBCHK_R3 :: IUT1 :: 312 :: sumit kumar :: 23-Mar-2017 :: Added  this because  , EachRec.ReversalCode value  kernel passes as null .
			END IF;

			IF EachRec.Remarks='RELINK' and ipUpdFor='RELINKUNSETTLED' THEN
				UPDATE ReverseTxnTempTbl
				SET ReversalCode ='4024'
				WHERE KeyString = ipKeyString;
				EachRec.ReversalCode := '4024';--FCIS_12.3.0.0.0$HSBCHK_R3 :: IUT1 :: 312 :: sumit kumar :: 23-Mar-2017 :: Added  this because  , EachRec.ReversalCode value  kernel passes as null .
			END IF;

			IF EachRec.Remarks= 'For MERGE/HIERARCHY Reversal'  and ipUpdFor='MH' THEN
				UPDATE ReverseTxnTempTbl
				SET ReversalCode ='4015'
				WHERE KeyString = ipKeyString;
				EachRec.ReversalCode := '4015';--FCIS_12.3.0.0.0$HSBCHK_R3 :: IUT1 :: 312 :: sumit kumar :: 23-Mar-2017 :: Added  this because  , EachRec.ReversalCode value  kernel passes as null .
			END IF;
			--FCIS_12.1.0.0.0$HSBCHK_R1 :: IUT1 :: 1221 :: Ajay Varma R :: 13-July-2016 :: End

			--FCIS_12.1.0.0$HSBCHK_R2 :: Thulasiram :: Fix for dividend amendment :: 19-Oct-2016 :: Start
			/*The below code is added to handle the reversal due to selective UH dividend amendment*/
			IF EachRec.Remarks = 'SELECTED UH DIVIDEND REVERSAL'  OR EachRec.Remarks = 'DIVIDEND REVERSAL' THEN
				BEGIN
					SELECT	ParamValue
					INTO	EachRec.ReversalCode
					FROM	ParamsTbl
					WHERE 	ParamCode 					= 'REVERSALCODE'
					AND		TRIM (UPPER (ParamText))	= 'SYS DIVIDEND REVERSAL'
					AND		ParamLanguage				= (
															SELECT 	LanguageCode
															FROM 	LangSupportTbl
															WHERE 	DefaultLang <> 0
														  );
				EXCEPTION
					WHEN NO_DATA_FOUND THEN
						EachRec.ReversalCode := '4016';
				END;
				UPDATE 	ReverseTxnTempTbl
				SET 	ReversalCode 	= EachRec.ReversalCode
				WHERE 	KeyString 		= ipKeyString;
			END IF;
			--FCIS_12.1.0.0$HSBCHK_R2 :: Thulasiram :: Fix for dividend amendment :: 19-Oct-2016 :: End
			--Tarun@HSBC UAT 12.4/290 Changes 09-Aug-2019 Start
			IF EachRec.Remarks = 'One Legged Transfer Reversal' THEN
					BEGIN
						SELECT	ParamValue
						INTO	EachRec.ReversalCode
						FROM	ParamsTbl
						WHERE 	ParamCode 					= 'REVERSALCODE'
						AND		TRIM (UPPER (ParamText))	= 'OPS UH ERROR'
						AND		ParamLanguage				= (
																SELECT 	LanguageCode 
																FROM 	LangSupportTbl 
																WHERE 	DefaultLang <> 0
															  );
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							EachRec.ReversalCode := '0517';
					END;
					UPDATE 	ReverseTxnTempTbl
					SET 	ReversalCode 	= EachRec.ReversalCode
					WHERE 	KeyString 		= ipKeyString;
			END IF;
			--Tarun@HSBC UAT 12.4/290 Changes 09-Aug-2019 End
			--Tarun@HSBC UAT 12.4/306 Changes 21-Aug-2019 Start
			IF EachRec.Remarks = 'For ShareClassConv' THEN
					BEGIN
						SELECT	ParamValue
						INTO	EachRec.ReversalCode
						FROM	ParamsTbl
						WHERE 	ParamCode 					= 'REVERSALCODE'
						AND		TRIM (UPPER (ParamText))	= 'OPS UH ERROR'
						AND		ParamLanguage				= (
																SELECT 	LanguageCode 
																FROM 	LangSupportTbl 
																WHERE 	DefaultLang <> 0
															  );
					EXCEPTION
						WHEN NO_DATA_FOUND THEN
							EachRec.ReversalCode := '0517';
					END;
					UPDATE 	ReverseTxnTempTbl
					SET 	ReversalCode 	= EachRec.ReversalCode
					WHERE 	KeyString 		= ipKeyString;
			END IF;
			--Tarun@HSBC UAT 12.4/306 Changes 21-Aug-2019 End

			--MohanMedasani@UAT/858 Changes 27-DEC-19 Starts
			-- TAO J2EE :: Khushi :: GDTA-15090 :: 15-May-2025 :: Starts
			-- Below code is not required as reversalcode is updated in REVERSETXNTEMPTBL in PkgUploadTransaction as part of SR 3-39511593721
			/*IF EachRec.Remarks ='For Transaction Upload' and EachRec.ReversalCode Is Null  Then
				tReversalCode := null;
				BEGIN
					SELECT REVERSALCODE
					INTO tReversalCode
					FROM REVERSETXNTEMPTBL_CUSTOM
					WHERE  TransactionNumber = EachRec.TransactionNumber
					and KeyString = ipKeyString;

					UPDATE 	ReverseTxnTempTbl
					SET 	ReversalCode 	= tReversalCode
					WHERE 	KeyString 		= ipKeyString
					AND     TransactionNumber = EachRec.TransactionNumber;

					EachRec.ReversalCode := tReversalCode;

					DELETE from REVERSETXNTEMPTBL_CUSTOM where TransactionNumber = EachRec.TransactionNumber
					and KeyString = ipKeyString;
				EXCEPTION
				WHEN OTHERS Then
					EachRec.ReversalCode := 'EX';
				END;
			END if;*/
			-- TAO J2EE :: Khushi :: GDTA-15090 :: 15-May-2025 :: Ends
			--MohanMedasani@UAT/858 Changes 27-DEC-19 End
			IF EachRec.ReversalCode Is Null THEN
				tErrorCode      := 'E-REVERSALCODENULL';
				tErrorNumber    := '20037';
				tErrorMsg       := 'Reversal Code Is Null';
				tErrTable       := 'ConsolidatedTxnTbl';

				Dbg ('Raise Continue Next 1');
				RAISE ContinueNext;
			END IF;

            -- FCIS_12.4.0.0$HSBCHK_R5:: Jyothi Reddy Bandi :: 18-December-2017 ::IUT1 Issue 592 :: Starts
           IF c_UpdateConsTbl%ISOPEN THEN
				CLOSE c_UpdateConsTbl;
            END IF;
            -- FCIS_12.4.0.0$HSBCHK_R5:: Jyothi Reddy Bandi :: 18-December-2017 ::IUT1 Issue 592 :: Ends
			Open c_UpdateConsTbl(EachRec.TransactionNumber);
			Fetch c_UpdateConsTbl Into ConsTxnRec;
			tTransactionType := ConsTxnRec.TransactionType;
			tCommunicationMode := ConsTxnRec.CommunicationMode;
			dbg('After Fetch');
			IF c_UpdateConsTbl%NotFound THEN
				CLOSE c_UpdateConsTbl;
				tErrorCode      := 'E-NOTFOUND';
				tErrorNumber    := '20037';
				tErrorMsg       := 'Transaction Not found';
				tErrTable       := 'ConsolidatedTxnTbl';
				dbg('Raise Continue Next 2');
				RAISE ContinueNext;
			END IF;
			--FCIS_12.4.0.0.0$HSBCHK_R6  ::GO  :: Manisha :: 02-Jan-2018 :: Start
				tRevSubTxnNumPS := 0;

				spValReverseTransaction (ConsTxnRec.TransactionNumber,ConsTxnRec.ReferenceNumber, ConsTxnRec.FundID,tErrorCode);
				IF  tErrorCode <> 'I-SUCCESS' THEN
					Dbg('spValReverseTransaction tErrorCode'||tErrorCode);
						Raise ContinueNext;
				END IF;
	
			IF NVL(ConsTxnRec.TransactionType,'~') ='04' THEN
			
				SELECT 	COUNT(*)
				INTO 	tCount
				FROM 	Goswiftjobchktbl_Custom
				-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Starts
				--WHERE 	LEGALENTITY IN (SELECT LEGALENTITY FROM FUNDDEMOGRAPHICSTBL WHERE FUNDID = ConsTxnRec.FundID  AND LATESTRULE <> 0 AND AUTH_STAT = 'A');
				WHERE MANAGEMENTCOMPANY IN (
					SELECT fc.MANAGEMENTCOMPANY 
					FROM FUNDDEMOGRAPHICSTBL fd, FundCustomInfoTbl_Custom fc 
					WHERE fd.FUNDID = ConsTxnRec.FundID  
					AND fd.LATESTRULE <> 0 
					AND fd.AUTH_STAT = 'A' 
					AND fd.fundid=fc.fundid 
					AND fd.RuleEffectivedate=fc.RuleEffectivedate);
				-- TAO J2EE :: Khushi :: SubTA_GlobalOrder :: 02-Jul-2024 :: Ends
				dbg('1 mjr '|| tCount);
		
				IF tCount <> 0 THEN
					tErrorCode    := 'E-GOPROCESSING';
					tErrorNumber  := 24648;
					tErrorMsg  := 'GO Consolidation processing /Swift Order sending is running . Transaction cannot be Edited/Amended/Deleted/Reversed.';
					raise ContinueNext;
				END IF;
		
				BEGIN
					tSubTransactionNumber := NULL;
					tSubReferenceNumber := NULL;

					SELECT 	TransactionNumber, ReferenceNumber, FundID
					INTO 	tSubTransactionNumber, tSubReferenceNumber, tSubFundID
					FROM 	ConsolidatedTxnTbl
					WHERE 	ReferenceNumber = ConsTxnRec.TransactionNumber
					AND 	REFTYPE IN ('PS')
					AND TransactionType = '02';
				EXCEPTION
				WHEN OTHERS THEN
					tSubTransactionNumber := NULL;
				END;

				IF tSubTransactionNumber IS NOT NULL THEN
					tRevSubTxnNumPS := 1;
					spValReverseTransaction (tSubTransactionNumber,tSubReferenceNumber, tSubFundID,tErrorCode);
					IF  tErrorCode <> 'I-SUCCESS' THEN
						Dbg('spValReverseTransaction tErrorCode'||tErrorCode);
						Raise ContinueNext;
					END IF;
				END IF;
			END IF;
			--FCIS_12.4.0.0.0$HSBCHK_R6  ::GO  :: Manisha :: 02-Jan-2018 :: End	
			--tLogTxnNo := EachRec.TransactionNumber; --nagaraju b on 12_Apr_2016
			dbg('tLogTxnNo------->'||tLogTxnNo);
			dbg('Check For Reversal Code');
			IF tAFSSpecIFic <> 0 THEN
				IF ipUserID != 'HANDOFF' THEN
					SELECT InstallType INTO vDistribInstln
					FROM Moduleprofilesyn
					WHERE ModuleId = ipModuleID;
					tParamText := Null;
					FOR EachRec in C_ChkFMAllowToRev_Custom(ipModuleID) LOOP
						tParamText	:= EachRec.ParamText;
					END LOOP;
					IF Nvl(Trim(tParamText),'N') <> 'Y' THEN
						IF  vDistribInstln = 'M' THEN
							vTxnCount := 0;
							SELECT Count(*) Into vTxnCount
							FROM FCIS_TransactionLinkTbl
							WHERE SourceFundId = ConsTxnRec.FundId
							AND DestTxnNumber = ConsTxnRec.TransactionNumber;
							IF vTxnCount > 0 THEN
								tErrorCode      := 'E-DISTTTXN';
								tErrorNumber    := '20037';
								tErrorMsg       := 'Distributor Transactions Cannot be Reversed In R';
								tErrTable       := 'ConsolidatedTxnTbl';
								ISDebug.Writeline('Raise Continue Next 3');
								Raise ContinueNext;
							END IF;
						END IF;
					END IF;
				END IF;
			END IF;

	  		spCmnCheckClientCtry('CHECKTHRESHOLD',tThresholdSpecIFic,ipModuleID);
				Dbg('tThresholdSpeicIFic' || tThresholdSpecIFic);
				IF tThresholdSpecIFic <> 0 AND ConsTxnRec.TransactionType IN ('01','02','03') THEN
					Dbg('ConsTxnRec.FundID-->' || ConsTxnRec.FundID);
					PkgTxnBll_Custom.spValidateOutFlowThreshold(ConsTxnRec.FundID,
																'R',
																ConsTxnRec.TransactionType,
																ConsTxnRec.TransactionNumber,
																ConsTxnRec.AmountApplied,
																ConsTxnRec.UnitsApplied,
																null,
																ConsTxnRec.TransactionMode,
																ConsTxnRec.TransactionCurrency,
																ConsTxnRec.TransactionCurrencyAmount,
																ipModuleID,
																opValid,
																opRestrictionCount,
																opTotalOutFlow,
																opFamilyID,
																opPriceRestriction);
						IF opValid = TRUE THEN
								Dbg('Update FundFamilyDefredTbl_Custom');
								Dbg('TotalOutflow-->' || opTotalOutflow);
								Dbg('PRICERESTRICTION-->' || opPRICERESTRICTION);
								Dbg('RESTRICTIONCOUNT-->' || opRESTRICTIONCOUNT);
								Dbg('FamilyID-->' || opFamilyID);

								UPDATE FundFamilyDefredTbl_Custom
								SET SumOutFlow = opTotalOutflow,
								PriceRestriction = opPriceRestriction,
								RestrictionCount = opRestrictionCount
								WHERE FamilyID = opFamilyID
								AND Auth_Stat = 'A';

							IF opPriceRestriction = 'A' THEN
							  tErrorCode      := 'W-THRESHOLD';
							  tErrorNumber    := '20056';
							  tErrorMsg       := 'Total Outflow for the day is more than the Threshold Value for the transaction ' ||EachRec.TransactionNumber;
							  splogwarnings;
							END IF;
						END IF;
				END IF;



		spCmnCheckClientCtry('REVFUTURETXN', tREVFUTURETXN, ipModuleID);
			  dbg('ConsTxnRec.TransactionDate: ' || ConsTxnRec.TransactionDate);
			  dbg('tAppDate: ' || tAppDate);
			  dbg('tREVFUTURETXN: ' || tREVFUTURETXN);

		--Pooja Sharma@HSBC PROD HSSIS-20194 : 22-Mar-2021 : Starts
		DBG('Calling pkgCustomUtils_Custom.spRemoveErrorCodeFromOVPKS to supress errorcode "E-TXNREVDATEHOLIDAY"');
				
		PKGCUSTOMUTILS_CUSTOM.SPREMOVEERRORCODEFROMOVPKS('E-TXNREVDATEHOLIDAY');
		--Pooja Sharma@HSBC PROD HSSIS-20194 : 22-Mar-2021 : Ends
		
		IF ConsTxnRec.TransactionDate > tAppDate and tREVFUTURETXN <> 0 THEN
				dbg('Entering here if ConsTxnRec.TransactionDate > tAppDate');
				tErrorCode   := 'E- REVFUTURETXN';
				tErrorNumber := '20890';
				tErrorMsg    := 'Future Dated Transaction cannot be reversed';
				tErrTable    := 'ConsolidatedTxnTbl';
				dbg('Raise Continue Next 4');
				Raise ContinueNext;
		ELSE
			IF ConsTxnRec.TransactionDate <= tAppDate and tREVFUTURETXN <> 0 THEN
			  dbg('Entering here if ConsTxnRec.TransactionDate <= tAppDate');
			  spGetTxnDateForFund_h_custom( ConsTxnRec.FundId,
										  ConsTxnRec.TransactionType,
										  tAppDate,
										  ConsTxnRec.TransactionDate,
										  ipModuleID,
										  tErrorCode,
										  tErrorMsg,
										  opTransactionDate,
										  ConsTxnRec.UnitHolderId);
			  dbg('opTransactionDate from spGetTransactionDateForFund in spValidateTransactions is: ' ||  opTransactionDate);
			  If opTransactionDate > tAppDate and tREVFUTURETXN <> 0 THEN
				dbg('Entering here if opTransactionDate > tAppDate');
				tErrorCode   := 'E- REVFUTURETXN';
				tErrorNumber := '20890';
				tErrorMsg    := 'Future Dated Transaction cannot be reversed';
				tErrTable    := 'ConsolidatedTxnTbl';
				dbg('Raise Continue Next 5');
				Raise ContinueNext;
			  END IF;
			END IF;
		END IF;

		EXCEPTION
		   WHEN ContinueNext THEN
			   dbg('Keystring----->'||ipKeyString);
			   dbg('tLogTxnNo---->'||tLogTxnNo);
			   ROLLBACK to ReverseTxn_Custom;
			   DELETE FROM ReverseTxnTempTbl WHERE KeyString = ipKeyString and TransactionNumber=tLogTxnNo;
			   spLogError(ipKeyString,tLogTxnNo);
			   tTemp := 1 ;
		   WHEN OTHERS THEN
				ROLLBACK to ReverseTxn_Custom;
				DELETE FROM ReverseTxnTempTbl WHERE  KeyString = ipKeyString and TransactionNumber=tLogTxnNo ;
				spLogError(ipKeyString,tLogTxnNo);
				tTemp := 1 ;
		END;

		IF tTemp = 0 THEN
		  INSERT INTO ReverseTxnTempTbl_Custom(   TransactionNumber,
												  Remarks,
												  Mod_no,
												  KeyString,
												  ReversalCode,
												  Txn_Save_time,
												  Txn_Auth_Time,
												  SourceEntityID,
												  Record_Stat,
												  Once_Auth,
												  TransactionType,
												  CommunicationMode)

										  VALUES (	EachRec.TransactionNumber,
													EachRec.Remarks,
													EachRec.Mod_no,
													EachRec.KeyString,
													EachRec.ReversalCode,
													EachRec.Txn_Save_time,
													EachRec.Txn_Auth_Time,
													EachRec.SourceEntityID,
													EachRec.Record_Stat,
													EachRec.Once_Auth,
													tTransactionType,
													tCommunicationMode);

  		END IF;
	END LOOP;
	Dbg ('***************spReverseTransactions_PreCustom END***************************');
	

END spReverseTxnsPre_h_Custom;
/