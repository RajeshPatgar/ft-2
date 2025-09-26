CREATE OR REPLACE PROCEDURE spCmnGenTxnNum_h_custom
(
ipTransactionCode in char,
opErrorCode out varchar2 ,
opErrorAddMsg out varchar2,
opTransactionNumber out varchar2,
ipTransactionType in varchar2:='T',
ipstrKeyString IN  SpResultTbl.KeyString%type := NULL
)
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
/*-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
STORED PROCEDURE           :spCmnGenTxnNum_h_custom
PURPOSE                    :Generate Next Transaction Number for a given Type
ARGUMENTS                  :TransactionCode
RETURN VALUE                       :None
OUTPUT PARAMETERS          :ErrorCode, ErrorAddMsg,TransactionNumber
STORED PROCEDURES CALLED   :None
ERROR CODES                :I-SUCCESS,E-SQLERR
AUTHOR                     :K N Ullas
DATE CREATED               :28-12-98
CHANGE LOG                 :
CHANGED BY         	   :Manohar
REASON                     :The procedure should generate a 12 length reference number if ipTransactionCode is 'BA'
				    (Gen Interface -- Unitholders)
CHANGE  DATE               :1.2.1999
CHANGED BY         	   :Manohar/Arvind
REASON                     :The procedure should generate a 12 length reference number if ipTransactionCode is '47'
				    (Authrep - Unitholders)
CHANGE  DATE               :12.2.1999

CHANGED BY         	   :Anuradha R
REASON                     :Savepoint not allowed in distributed scenario  - therefore commented
CHANGE  DATE               :07-SEP-2001
CHANGED BY         	   :Naveen M
REASON                     :FCIS 4.5 BM + FMG Porting
CHANGE  DATE               :01-JAN-2002
CHANGED BY         	   :GD
REASON                     :Input parameter had been missed out
CHANGE  DATE               :03-JAN-2002
CHANGED BY         	   	   :Ambu
REASON                     :SCF#200
CHANGE  DATE               :22-Mar-2002

CHANGED BY         	   :Lakshmi Narayana L
REASON                     :AFS Retro Changes for AFS-UAT5.5/221
CHANGE  DATE               :22-Sep-2004

CHANGED BY         	   	   :Ganesh.A
REASON                     :FCIS 9.2
CHANGE  DATE               :17-Feb-2011

CHANGED BY           	   :  Uma Bharathi M
CHANGE  DATE               :  01-Sep-2014 
REASON                     :  SQL injection issue
SEARCH STRING              :  FCIS 12.0.4 Security Issue(19463522) 

CHANGED BY         			: Joseph Raju Kurien
CHANGE  DATE        	 	: 04-May-2016
REASON 						: For HSBC upgrade

CHANGED BY         			: Sanjay Ajit
CHANGE  DATE        	 	: 24-Jun-2019
REASON 						: Changes done to increase the sequence length for Keytring to 9999999
SEARCH STRING               :  Sanjay Ajit @ HSBCUKTA UAT 12.4/218
------------------------------------------------------------------------*/

AS

tTransactionYear 		TransactionTbl.TransactionYear%Type;
tTransactionJulianDate 		TransactionTbl.Transaction_JulianDate%Type;
tTransactionSerialNumber 	TransactionTbl.TransactionSerialNumber%Type;
genTransactionNumber 		varchar2(16);
gROWCOUNT 			int; /* For storing error status */
tErrorTable			SPResultTbl.TableName%Type;
tErrorCode			SPResultTbl.ErrorCode%Type;
tMaxSerialNo		number(10);
-- satya BM
tSerialSequence     	Varchar2(255);
--Lakshmi Narayana, AFS Retro Changes on 22-Sep-2004, Sudhakar@AFS-UAT5.5/221 on 13-Jul-2004 Start
tdatestring		varchar2(10);
tAFSSpecific			ClientCtryTbl.FunctionApplicable%Type ;
tModuleID				DefaultsTbl.FPKey%TYPE;
tDefaultAMCId			DefaultsTbl.DefaultAMCId%TYPE;
tAMCNum					VARCHAR2(2);
v_hdfcrefno     varchar2(50);
--Lakshmi Narayana, AFS Retro Changes on 22-Sep-2004, Sudhakar@AFS-UAT5.5/221 on 13-Jul-2004 End
--Joseph for HSBC upgrade start
--Vazeem@HSBC FCIS6.3/159 Start
tMultiAMC				ClientCtryTbl.FunctionApplicable%Type;
tInstalledEntity		FcisInstalledEntityTbl.InstalledEntityId%Type;
--Vazeem@HSBC FCIS6.3/159 End
--Joseph for HSBC upgrade end
--FCIS_12.4.0.0.0$HSBCHK_R17 :: generate Switch-in txn number :: Subasre :: 16-jul-2020 :: START
tsubscriptiontxnnum pseudoswitchdetailstbl_custom.subscriptiontxnnumber%TYPE := NULL;
-- FCIS_12.4.0.0.0$HSBCHK_R17 :: generate Switch-in txn number :: Subasre :: 16-jul-2020 :: end
PROCEDURE Dbg(p_msg VARCHAR2)  IS
l_Msg     VARCHAR2(32767);
BEGIN
l_Msg := 'spCmnGenTxnNum_h_custom ==>'||p_Msg;
Debug.Pr_Debug('UT' ,l_Msg);
NULL;
END Dbg;

--FCIS 12.0.4 Security Issue(19463522) Starts
FUNCTION fn_IsFirstDigit_no(p_FieldVal  IN VARCHAR2)
RETURN BOOLEAN
AS
l_int   NUMBER;
BEGIN
    Dbg('Value comes here : '||p_FieldVal);
    l_int := TO_NUMBER(SUBSTR(p_FieldVal,1,1));
    Dbg('Valid first Number digit : '||l_int);
    RETURN TRUE;
EXCEPTION
    WHEN OTHERS THEN
		--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Starts
		--Commenting the below since error is displayed in debug
        --Dbg('Not Valid first Number digit : '||SQLERRM);
		Dbg('Not Valid first Number digit..');
		--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Ends
        RETURN FALSE;
END fn_IsFirstDigit_no;
--FCIS 12.0.4 Security Issue(19463522) Ends

BEGIN
	dbg('Inside txn/Ref number generation='||ipTransactionCode);
	IF (ipTransactionCode = '') OR ipTransactionCode IS NULL then
	-- FCIS 5.3 ErrorMessage Related Changes. Reading Error Messages from Table. Changed by system on 21-Jan-2003 10:56:02
	--	opErrorCode := 'E-INVTXNTYP';
		opErrorCode := 'E-TXNCDNOTFOUND';
		opErrorAddMsg := 'Transaction Code Not Found';
		opTransactionNumber := NULL;
		RETURN;
	END IF;

	--FCIS 4.6 Changes -Start - 07-sep-2001
	--SAVEPOINT GenTxnNum;
	--FCIS 4.6 Changes -End - 07-sep-2001


	dbg('Before select from transactiontbl'||ipTransactionType);
	-- Satya BM >>

	IF (ipTransactionType='T') then
		tErrorTable :='TransactionTbl';
		tErrorCode :='E-SELECT';
		dbg('Before Comparison'||pkggetdatesbatch.pkoldtxntype);
		pkggetdatesbatch.pkoldtxntype := '##'; --SAMEER@HSBC PROD/HSSIS-17156 Changes 17-AUG-2020 KeyString duplication changes 
		--START Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 13-Sep-2004
		if pkggetdatesbatch.pkoldtxntype <> ipTransactionCode then
			SELECT TransactionYear, Transaction_JulianDate into tTransactionYear,tTransactionJulianDate
			FROM TransactionTbl
			WHERE TransactionCode = ipTransactionCode;
			dbg('After select from transactiontbl'||tTransactionYear);
			dbg('After select from transactiontbl'||tTransactionJulianDate);
			pkggetdatesbatch.pktxntransactionyear				:= tTransactionYear;
			pkggetdatesbatch.pktxntransactionjuliandate			:= tTransactionJulianDate;
			pkggetdatesbatch.pkoldtxntype						:= ipTransactionCode;
			dbg('After Assignment Transactionyear: '||pkggetdatesbatch.pktxntransactionyear);
			dbg('After Assignment Julian Date: '||pkggetdatesbatch.pktxntransactionjuliandate);
			dbg('After Assignment TransactionType: '||pkggetdatesbatch.pkoldtxntype);

		else
			dbg('In Else block');
			tTransactionYear				:= pkggetdatesbatch.pktxntransactionyear;
			tTransactionJulianDate			:= pkggetdatesbatch.pktxntransactionjuliandate;
			dbg('In Else block..1'||tTransactionYear);
			dbg('In Else block..1'||tTransactionJulianDate);
		end if;
		--END Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 13-Sep-2004
	ELSE
		dbg('In Referencetbl block');
		tErrorTable :='ReferenceTbl';
		tErrorCode :='E-SELECT';

		--START Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 13-Sep-2004
		dbg('pkggetdatesbatch.pkoldreftype'||pkggetdatesbatch.pkoldreftype);
		dbg('ipTransactionCode'||ipTransactionCode);
		if pkggetdatesbatch.pkoldreftype <> ipTransactionCode then
			dbg('Before selection from Referencetbl'||ipTransactionCode);
			SELECT TransactionYear, Transaction_JulianDate into tTransactionYear,tTransactionJulianDate
			FROM ReferenceTbl
			WHERE TransactionCode = ipTransactionCode;
			dbg('After selection from Referencetbl'||ipTransactionCode);
			dbg('pkggetdatesbatch.pkreftransactionyear'||pkggetdatesbatch.pkreftransactionyear);
			dbg('pkggetdatesbatch.pkreftransactionyear'||pkggetdatesbatch.pkreftransactionjuliandate);		

			pkggetdatesbatch.pkreftransactionyear				:= tTransactionYear;
			pkggetdatesbatch.pkreftransactionjuliandate			:= tTransactionJulianDate;
			pkggetdatesbatch.pkoldreftype						:= ipTransactionCode;
			dbg('After assignment pkggetdatesbatch.pkreftransactionyear'||pkggetdatesbatch.pkreftransactionyear);
			dbg('After assignment  pkggetdatesbatch.pkreftransactionyear'||pkggetdatesbatch.pkreftransactionjuliandate);

		else
			tTransactionYear				:= pkggetdatesbatch.pkreftransactionyear;
			tTransactionJulianDate			:= pkggetdatesbatch.pkreftransactionjuliandate;
			dbg('In Else block..2'||tTransactionYear);
			dbg('In Else block..2'||tTransactionJulianDate);
		end if;
		--END Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 13-Sep-2004
	END IF;

	dbg('Before forming sequence'||ipTransactionType);			
	IF (ipTransactionType='T') then
		IF fn_IsFirstDigit_no(ipTransactionCode) THEN --FCIS 12.0.4 Security Issue(19463522)
			tSerialSequence := 'TXN'||ipTransactionCode ||'SEQ' || '.NEXTVAL' ;
		--FCIS 12.0.4 Security Issue(19463522) Starts
	    ELSE
			tSerialSequence := 'TXN'||dbms_assert.simple_sql_name(ipTransactionCode) ||'SEQ' || '.NEXTVAL' ;
		END IF;
		--FCIS 12.0.4 Security Issue(19463522) Ends
	ELSE
	   IF fn_IsFirstDigit_no(ipTransactionCode) THEN --FCIS 12.0.4 Security Issue(19463522)
			tSerialSequence := 'REF'||ipTransactionCode ||'SEQ' || '.NEXTVAL';
	   --FCIS 12.0.4 Security Issue(19463522) Starts
	   ELSE
			tSerialSequence := 'REF'||dbms_assert.simple_sql_name(ipTransactionCode) ||'SEQ' || '.NEXTVAL';
	   END IF;
	   --FCIS 12.0.4 Security Issue(19463522) Ends
	END IF;
	dbg('After forming sequence'||tSerialSequence);	
	-- SATYA BM
	-- For more frequenctly Used Txn Types we can hardcode so that parse time(75%) is reduced !!
	---- AMBU Commented as this code was making objects invalid in EOD. while execution of spRecreateSequences SCF#200 start 21-Mar-2002
	/***
	IF 	ipTransactionCode = '02' AND ipTransactionType='T'  THEN
		SELECT TXN02SEQ.NEXTVAL into tTransactionSerialNumber FROM DUAL;
	ELSIF ipTransactionCode = '03'  AND ipTransactionType='T' THEN
		SELECT TXN03SEQ.NEXTVAL into tTransactionSerialNumber FROM DUAL;
	ELSE
	***/

		dbg('Before executing sequence'||tSerialSequence);
		-- FCIS_12.4.0.0.0$HSBCHK_R17 :: SOnar fix :: Subasre :: 28-jul-2020 :: start
		--tSerialSequence := ' SELECT ' || tSerialSequence || '  FROM DUAL';
		--EXECUTE IMMEDIATE  tSerialSequence INTO  tTransactionSerialNumber;
		EXECUTE IMMEDIATE  ' SELECT ' || tSerialSequence || '  FROM DUAL' INTO  tTransactionSerialNumber;
		-- FCIS_12.4.0.0.0$HSBCHK_R17 :: Sonar Fix :: Subasre :: 28-jul-2020 :: end
		dbg('After executing sequence'||tTransactionSerialNumber);
	-- END IF; AMBU END 21-Mar-2002 SCF#200
	-- SATYA BM

	--Lakshmi Narayana, AFS Retro Changes on 22-Sep-2004, Prathish@AFS - SIT5.5/127 - 24-May-2004 - Start
	dbg('Before selecting from defaultstbl');	
	BEGIN
		--9NT1440-FCIS 9.2-Kernel-SFR#11782704 ?GANESH -17-FEB-2011 ?STARTS -				
		SELECT FPKey, DefaultAMCId INTO tModuleID, tDefaultAMCId		
		FROM DefaultsTbl WHERE FPKey LIKE 'FMG%' AND ROWNUM=1
		AND DEFAULTAMCID = (SELECT INSTALLEDENTITYID FROM FCISINSTALLEDENTITYTBL);	--Sriram@UAT/749 Changes 25-OCT-19		
		--FROM DefaultsTbl WHERE FPKey LIKE 'FMG%';
		--9NT1440-FCIS 9.2-Kernel-SFR#11782704 ?GANESH -17-FEB-2011 ?STARTS -
		dbg('After selecting from defaultstbl'||tModuleID);	
		dbg('After selecting from defaultstbl'||tDefaultAMCId);	
	EXCEPTION
		WHEN OTHERS THEN
			dbg('In when others block');	
			tModuleID := NULL;
			tDefaultAMCId := NULL;
	END;

	--Joseph for HSBC upgrade start
	--Vazeem@HSBC FCIS6.3/159 Start
	/*
	dbg('Before selecting clientctry');	
	spCmnCheckClientCtry('AFSSPECIFIC', tAFSSpecific, tModuleID);
	dbg('After selecting clientctry'||tAFSSpecific);	
	IF tAFSSpecific != 0 THEN
		dbg('Amc/Dist ID is:' || tDefaultAMCId);
		BEGIN
			SELECT 	AMCSerialNumber INTO tAMCNum
			FROM 	AMCSerialNumberTbl
			Where 	AMCID = tDefaultAMCId
			And 	ROWNUM = 1;
			tAMCNum := LPAD(tAMCNum, 2, '0');
		EXCEPTION
			WHEN OTHERS THEN
				tAMCNum := '99';
		END;
	END IF;
	dbg('After selecting AMCSerialNumberTbl'||tAMCNum);
	*/
	spCmnCheckClientCtry('MULTIPLEAMCDIST', tMultiAMC, tModuleID);
	IF tMultiAMC <> 0 THEN
		BEGIN
			SELECT INSTALLEDENTITYID INTO tInstalledEntity
			FROM FCISINSTALLEDENTITYTBL;

			SELECT PARAMTEXT INTO tAMCNum
			FROM   PARAMSTBL
			WHERE  PARAMCODE = 'SEGMENTSEQ'
			AND    PARAMVALUE = tInstalledEntity
			AND    PARAMLANGUAGE = (SELECT LANGUAGECODE FROM LANGSUPPORTTBL WHERE DEFAULTLANG <> 0);
		EXCEPTION
			WHEN OTHERS THEN
				tAMCNum := '99';
		END;
	END IF;
	--Vazeem@HSBC FCIS6.3/159 End
	--Joseph for HSBC upgrade end	
	--Lakshmi Narayana, AFS Retro Changes on 22-Sep-2004, Prathish@AFS - SIT5.5/127 - 24-May-2004 - End



	/*
	IF (ipTransactionType='T') then
		tErrorTable :='TransactionTbl';
		tErrorCode :='E-SELECT';
		SELECT TransactionYear, Transaction_JulianDate, TransactionSerialNumber  into tTransactionYear,tTransactionJulianDate,tTransactionSerialNumber
		FROM TransactionTbl
		WHERE TransactionCode = ipTransactionCode;
	ELSE
		tErrorTable :='ReferenceTbl';
		tErrorCode :='E-SELECT';
		SELECT TransactionYear, Transaction_JulianDate, TransactionSerialNumber  into tTransactionYear,tTransactionJulianDate,tTransactionSerialNumber
		FROM ReferenceTbl
		WHERE TransactionCode = ipTransactionCode;
	END IF;
	*?

	/* Assign error status for later checking of the same */
	--	tTransactionSerialNumber :=  tTransactionSerialNumber + 1;

	-- Satya BM <<

	/* Manohar 1.2.99 , For GenInterface with transaction code as 'BA' or '47', maxserial number is 99999 */
	--Harsh FMG Porting 25/Oct/2001 start
	--IF ipTransactionCode in ('BA','47') then

	-- SATYA BM for help desk
	--IF ipTransactionCode in ('BA','47', '43') then
	--fcis 5.5 interface change
	
	--Joseph for HSBC upgrade start
	/*
	--IF ipTransactionCode in ('BA','47', '43','HD') then
	IF ipTransactionCode in ('BA','47', '43','HD', 'FR') then
	--Harsh FMG Porting 25/Oct/2001 end
		tMaxSerialNo := 99999;
	ELSE
		tMaxSerialNo := 9999999;
	END IF;
	*/
	--Sudhakar@HSBC FCIS6.3 UAT/MOCK/354 On 29-Nov-2006 Start
	IF ipTransactionCode in ('BA','47', '43','HD') then
	--IF ipTransactionCode in ('BA','47', '43','HD', 'FR') then
	--Sudhakar@HSBC FCIS6.3 UAT/MOCK/354 On 29-Nov-2006 End
	--Harsh FMG Porting 25/Oct/2001 end
	--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS - SIT5.5/127 - 24-May-2004 - Start)
			--tMaxSerialNo := 99999;
			IF tMultiAMC = 0 THEN	--Vazeem@HSBC FCIS6.3/159 tAFSSpecific changed to tMultiAMC.
				tMaxSerialNo := 99999;
			ELSE
				--Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 Start
				If ipTransactionCode = 'BA' Then
					tMaxSerialNo := 99999;
				Else
				--Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 End
				tMaxSerialNo := 999;
				--Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 Start
				End if;
				--Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 end
			END IF;
	--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS - SIT5.5/127 - 24-May-2004 - End)
	ELSE
	--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS - SIT5.5/127 - 24-May-2004 - Start)
	--tMaxSerialNo := 9999999;
	--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Starts
	--IF tMultiAMC = 0 THEN	--Vazeem@HSBC FCIS6.3/159 tAFSSpecific changed to tMultiAMC.
	Dbg('tMultiAMC: '||tMultiAMC);
	Dbg('ipTransactionCode: '||ipTransactionCode);
	--Sanjay Ajit @ HSBCUKTA UAT 12.4/221 on 26th June 2019 Starts
	--IF tMultiAMC = 0 OR NVL(ipTransactionCode, '#') = 'KY' THEN
	--Vipul@HSBCMINT PROD HSSIS-31699 on 07-Sep-2023 Starts 
 	--IF tMultiAMC = 0 OR NVL(ipTransactionCode, '#') IN ('KY', 'EE') THEN
	IF tMultiAMC = 0 OR NVL(ipTransactionCode, '#') IN ('KY', 'EE', 'MG', 'MS', 'PL' , 'SW' ) THEN
	--Vipul@HSBCMINT PROD HSSIS-31699 on 07-Sep-2023 Ends
	--Sanjay Ajit @ HSBCUKTA UAT 12.4/221 on 26th June 2019 Ends
	--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Ends
		tMaxSerialNo := 9999999;
	ELSE
		tMaxSerialNo := 99999;
	END IF;
	--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS - SIT5.5/127 - 24-May-2004 - End)
	END IF;
	--Joseph for HSBC upgrade end
	--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Starts
	Dbg('Max Allowed Serial Number: '||tMaxSerialNo);
	Dbg('Actual Transaction Serial Number: '||tTransactionSerialNumber);
	--Vipul@HSBCMINT PROD HSSIS-31699 on 07-Sep-2023 Starts
	--IF NVL(ipTransactionCode, '#') = 'KY' THEN
	IF NVL(ipTransactionCode, '#') IN ( 'KY' , 'MG' , 'MS' , 'PL' , 'SW' ) THEN
	--Vipul@HSBCMINT PROD HSSIS-31699 on 07-Sep-2023 Ends
		Dbg('tTransactionYear Before: '||tTransactionYear);
		tTransactionYear := Substr(tTransactionYear, 3, 2);
		Dbg('tTransactionYear After: '||tTransactionYear);
	END IF;
	--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Ends

	/*   IF tTransactionSerialNumber > 9999999 then */
	IF tTransactionSerialNumber > tMaxSerialNo then
		--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Starts
		--dbg('Transaction Serial Number > 9999999');
		Dbg('Transaction Serial Number > '||tMaxSerialNo);
		--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Ends
		opErrorCode := 'E-TXNGEN';
		opErrorAddMsg := 'Transaction Number not generated';
		opTransactionNumber := NULL;
		RETURN;
	END if;

	--START Prasanna 23-Aug-2001.BM related changes
	/***IF ipTransactionType='T' then
		tErrorTable :='TransactionTbl';
		tErrorCode :='E-UPDATE';
		UPDATE TransactionTbl
		SET TransactionSerialNumber =  tTransactionSerialNumber
		WHERE TransactionCode =  ipTransactionCode;
	ELSE
		tErrorTable :='ReferenceTbl';
		tErrorCode :='E-UPDATE';
		UPDATE ReferenceTbl
		SET TransactionSerialNumber =  tTransactionSerialNumber
		WHERE TransactionCode =  ipTransactionCode;
	END IF;
	END IF;***/
	--END Prasanna 23-Aug-2001.BM related changes
	/*
	For conversion of Serial Number to a 'n' digit number
	Add n 0's in front
	Right trim it to n digits
	eg. for a 5 digit no. of 123
	add 5 0's to form 00000123
	right trim 5 digits to get it as 00123
	*/
	/* Generate a 12 character number if transaction code is 'ba' else 16 char number */
	/* Manohar 1.2.99 */
	--Harsh FMG Porting 25/Oct/2001 start
	--IF ipTransactionCode IN ('BA','47') THEN
	--fcis 5.5 interface change -added FR
	--Lakshmi Narayana, AFS Retro Changes on 22-Sep-2004, Sudhakar@AFS - SIT5.5 IMS Interface referencenumber generation changes start
	--IF ipTransactionCode IN ('BA','47','43','FR') THEN
	IF ipTransactionCode IN ('BA','47','43') THEN
	--Lakshmi Narayana, AFS Retro Changes on 22-Sep-2004, Sudhakar@AFS - SIT5.5 IMS Interface referencenumber generation changes End
	--Harsh FMG Porting 25/Oct/2001 end
	
		--Joseph for HSBC upgrade start
		/*
		genTransactionNumber :=  ipTransactionCode;
		genTransactionNumber :=  concat(genTransactionNumber,lpad(to_char(tTransactionYear),2,'0'));
		genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionJulianDate),3,'0'));
		genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),5,'0'));
		*/
		--AFS Retro Hari@Blore 28/11/2005(Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 Start)
		IF tMultiAMC = 0 THEN	--Vazeem@HSBC FCIS6.3/159 tAFSSpecific changed to tMultiAMC.
		--AFS Retro Hari@Blore 28/11/2005(Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 End)
			genTransactionNumber :=  ipTransactionCode;
		--AFS Retro Hari@Blore 28/11/2005(Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 Start)
		Else	
			If ipTransactionCode = 'BA' Then
				genTransactionNumber :=  tAMCNum;
			Else
				genTransactionNumber :=  ipTransactionCode;
			End if;
		End if;
		--AFS Retro Hari@Blore 28/11/2005(Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 End)
		
		--AFS Retro Hari@Blore 28/11/2005(Sudhakar@AFS-LIVE5.7/620 on 13-Dec-2004 Start)
		--Last 2 bytes to be considered from the 4-digit Year
		--genTransactionNumber :=  concat(genTransactionNumber,lpad(to_char(tTransactionYear),2,'0'));
		genTransactionNumber :=  concat(genTransactionNumber,lpad(to_char(substr(tTransactionYear,3)),2,'0'));
		--AFS Retro Hari@Blore 28/11/2005(Sudhakar@AFS-LIVE5.7/620 on 13-Dec-2004 End)
		
		genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionJulianDate),3,'0'));
		--genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),5,'0'));
		--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS - SIT5.5/127 - 24-May-2004 - Start)
		IF tMultiAMC = 0 THEN	--Vazeem@HSBC FCIS6.3/159 tAFSSpecific changed to tMultiAMC.
			genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),5,'0'));
		ELSE
			--Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 Start
			If ipTransactionCode = 'BA' Then
				genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),5,'0'));
			Else
			--Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 End
				genTransactionNumber :=  concat(genTransactionNumber, tAMCNum);
				genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),3,'0'));
			--Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 Start
			End if;
			--Sudhakar@AFS-UAT5.5/475 on 22-Sep-2004 End
		END IF;
		--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS - SIT5.5/127 - 24-May-2004 - End)
		--Joseph for HSBC upgrade end


	-- SATYA BM FOR HELP DESK >>
	ELSIF ipTransactionCode = 'HD' THEN
		genTransactionNumber :=  lpad(to_char(tTransactionYear),4,'0');
		genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionJulianDate),3,'0'));
		--Joseph for HSBC upgrade start
		--genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),5,'0'));
		--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS - SIT5.5/127 - 24-May-2004 - Start)
		IF tMultiAMC = 0 THEN	--Vazeem@HSBC FCIS6.3/159 tAFSSpecific changed to tMultiAMC.
			genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),5,'0'));
		ELSE
			genTransactionNumber :=  concat(genTransactionNumber, tAMCNum);
			genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),3,'0'));
		END IF;
	--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS - SIT5.5/127 - 24-May-2004 - End)
		--Joseph for HSBC upgrade end
	-- SATYA BM FOR HELP DESK <<
	--Lakshmi Narayana, AFS Retro Changes on 22-Sep-2004, Sudhakar@AFS-UAT5.5/221 on 13-Jul-2004 Start
	--Sudhakar@AFS - SIT5.5 IMS Interface referencenumber generation changes start
	ELSIF ipTransactionCode = 'FR' THEN
		Select to_char(DateToday,'YYMMDD') into tdatestring FRom SysparamTbl;
		genTransactionNumber :=  tdatestring;
		--Joseph for HSBC upgrade start
		/*
		genTransactionNumber :=  concat(genTransactionNumber, tAMCNum);
		genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),4,'0'));
		*/
		--Sudhakar@HSBC, UAT6.2/133 on 09-Jun-2006 Start
		--Handling IMS Interface referencenumber generation for non AFS client
		IF tMultiAMC != 0 THEN	--Vazeem@HSBC FCIS6.3/159 tAFSSpecific changed to tMultiAMC.
			genTransactionNumber :=  concat(genTransactionNumber, tAMCNum);
			genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),4,'0'));
		ELSE	
			genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),6,'0'));
		END IF;
		--Sudhakar@HSBC, UAT6.2/133 on 09-Jun-2006 End
		--Joseph for HSBC upgrade end		
	--HDFC Interface referencenumber generation changes end
	--Dinesh Rajagopalan changed on 31st aug 2005
	ELSIF ipTransactionCode = 'HDFC' THEN
		dbg('Inside Txn/Refnumber generation');
		genTransactionNumber :=  lpad(to_char(tTransactionYear),4,'0');
		genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionJulianDate),3,'0'));
		genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),5,'0'));
    	dbg('Inside Txn/Refnumber generation-1-'||genTransactionNumber);
    	--suman>>
    	genTransactionNumber :=  concat('HDFCFCIS', substr(genTransactionNumber,5));
    	--v_hdfcrefno:=SUBSTR(genTransactionNumber,9);
    	dbg('Inside Txn/Refnumber generation-2-'||genTransactionNumber);
    	--genTransactionNumber :=pkgClientCtryStructures.pkhdfcrefnumber||v_hdfcrefno;
    	--suman<<
	--HDFC Interface referencenumber generation changes end
	ELSE
		dbg('Inside Else block ..genTransactionNumber'||genTransactionNumber);
		genTransactionNumber :=  ipTransactionCode;
		dbg('Inside Else block ..genTransactionNumber'||genTransactionNumber);
		--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Starts
		--genTransactionNumber :=  concat(genTransactionNumber,lpad(to_char(tTransactionYear),4,'0'));
		--Vipul@HSBCMINT PROD HSSIS-31699 on 07-Sep-2023 Starts
		--IF NVL(ipTransactionCode, '#') <> 'KY' THEN
		IF NVL(ipTransactionCode, '#') not in ( 'KY' , 'MG' , 'MS' , 'PL' , 'SW') THEN
		--Vipul@HSBCMINT PROD HSSIS-31699 on 07-Sep-2023 Ends
			genTransactionNumber :=  concat(genTransactionNumber,lpad(to_char(tTransactionYear),4,'0'));
			Dbg('genTransactionNumber <> KY 1: '||genTransactionNumber);
		ELSE
			genTransactionNumber :=  concat(genTransactionNumber,lpad(to_char(tTransactionYear),2,'0'));
			Dbg('genTransactionNumber = KY 1: '||genTransactionNumber);
		END IF;
		--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Ends
		dbg('Inside Else block ..genTransactionNumber'||genTransactionNumber);
		genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionJulianDate),3,'0'));
		dbg('Inside Else block ..genTransactionNumber'||genTransactionNumber);
		--Joseph for HSBC upgrade start
		
		--genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),7,'0'));
		--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS - SIT5.5/127 - 24-May-2004 - Start)
		IF tMultiAMC = 0 THEN	--Vazeem@HSBC FCIS6.3/159 tAFSSpecific changed to tMultiAMC.
			genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),7,'0'));
		ELSE
			--Sanjay Ajit @ HSBCUKTA UAT 12.4/221 on 26th June 2019 Starts
			IF NVL(ipTransactionCode, '#') <> 'EE' THEN
			--Sanjay Ajit @ HSBCUKTA UAT 12.4/221 on 26th June 2019 Ends
				genTransactionNumber :=  concat(genTransactionNumber, tAMCNum);
			--Sanjay Ajit @ HSBCUKTA UAT 12.4/221 on 26th June 2019 Starts
			END IF;
			--Sanjay Ajit @ HSBCUKTA UAT 12.4/221 on 26th June 2019 Ends
			--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Starts
			--genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),5,'0'));
			--Sanjay Ajit @ HSBCUKTA UAT 12.4/221 on 26th June 2019 Starts
			--IF NVL(ipTransactionCode, '#') <> 'KY' THEN
			--Vipul@HSBCMINT PROD HSSIS-31699 on 07-Sep-2023 Starts
			--IF NVL(ipTransactionCode, '#') NOT IN ('KY', 'EE') THEN
			IF NVL(ipTransactionCode, '#') NOT IN ('KY', 'EE' , 'MG' , 'MS' ,'PL' , 'SW' ) THEN
			--Vipul@HSBCMINT PROD HSSIS-31699 on 07-Sep-2023 Ends
			--Sanjay Ajit @ HSBCUKTA UAT 12.4/221 on 26th June 2019 Ends
				genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),5,'0'));
				Dbg('genTransactionNumber <> KY 2: '||genTransactionNumber);
			ELSE
				genTransactionNumber :=  concat(genTransactionNumber, lpad(to_char(tTransactionSerialNumber),7,'0'));
				Dbg('genTransactionNumber = KY 2: '||genTransactionNumber);
			END IF;
			--Sanjay Ajit @ HSBCUKTA UAT 12.4/218 on 24th June 2019 Ends
		END IF;
		--AFS Retro Hari@Blore 28/11/2005(Prathish@AFS - SIT5.5/127 - 24-May-2004 - End)
		--Joseph for HSBC upgrade end
		dbg('Inside Else block ..genTransactionNumber'||genTransactionNumber);
	END IF;

	-- Satya BM
	dbg('Before insert into TempTxnGenerationTbl');
	IF ipstrKeyString IS NOT NULL THEN
		BEGIN
		Delete From TempTxnGenerationTbl
		Where KEYSTRING = ipstrKeyString;

		Insert Into TempTxnGenerationTbl(TRANSACTIONNUMBER, ERRORCODE,KEYSTRING)
		Values(genTransactionNumber, 'I-SUCCESS',  ipstrKeyString);

		EXCEPTION
		WHEN OTHERS THEN

		Insert Into TempTxnGenerationTbl(TRANSACTIONNUMBER, ERRORCODE,KEYSTRING)
		Values(NULL, 'I-FAIL',  ipstrKeyString);
			opErrorCode := 'I-FAIL';
			opErrorAddMsg := substr('Insert Into TempTxnGenerationTbl'||sqlerrm,1,250);
			opTransactionNumber := ipTransactionCode;
			RETURN;
		END;
	END IF;
	-- Satya BM
	dbg('Transaction Number Generated ='||genTransactionNumber);
	-- FCIS_12.4.0.0.0$HSBCHK_R17 :: generate Switch-in txn number :: Subasre :: 16-jul-2020 :: start
	 tsubscriptiontxnnum  := pkgcommonsetget_custom.sfgetsubscriptiontxnnum;
	 dbg( ' tsubscriptiontxnnum :' || tsubscriptiontxnnum);
	IF tsubscriptiontxnnum IS NOT NULL AND ipTransactionCode = '02' THEN
	DBG(' SUBASRE INSIDE IF');
	dbg( ' tsubscriptiontxnnum :' || tsubscriptiontxnnum);
	genTransactionNumber := tsubscriptiontxnnum;
	dbg(' genTransactionNumber : '|| genTransactionNumber);
	END IF;	
	dbg('Transaction Number   ='||genTransactionNumber);
	-- FCIS_12.4.0.0.0$HSBCHK_R17 :: generate Switch-in txn number :: Subasre :: 16-jul-2020 :: END
	
	opTransactionNumber := genTransactionNumber;
	opErrorCode := 'I-SUCCESS';
	opErrorAddMsg := '';

EXCEPTION
	WHEN NO_DATA_FOUND THEN
		DBG('Error in Nodata found '||sqlerrm);
		opErrorCode := tErrorCode;
		opErrorAddMsg := tErrorTable;
		opTransactionNumber := ipTransactionCode;
		RETURN;

	WHEN OTHERS THEN
		DBG('Error in When others '||sqlerrm);
		opErrorCode := tErrorCode;
		opErrorAddMsg := tErrorTable;
		opTransactionNumber := ipTransactionCode;
		RETURN;
END spCmnGenTxnNum_h_custom;
/
