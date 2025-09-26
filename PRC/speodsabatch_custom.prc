CREATE OR REPLACE Procedure spEODSABatch_Custom(ipKeyString IN SPRESULTTBL.KEYSTRING%Type,
                                         ipAppDate   IN SYSPARAMTBL.DATETODAY%Type,
                                         ipModuleID   IN MODULEPROFILETBL.MODULEID%Type) AS
/***************************************************************************************************************************
**  This source is part of the Oracle FLEXCUBE Investor Servicing Software System
**  and is copyrighted by Oracle Financial Services Software Limited .
**  All rights reserved.  No part of this work may be reproduced,
**  stored in a retrieval system, adopted or transmitted in any form or
**  by any means, electronic, mechanical, photographic, graphic,
**  optic recording or otherwise, translated in any language or
**  computer language, without the prior written permission of
**  Oracle Financial Services Software Limited .
**
**  Oracle Financial Services Software Limited .
**  10-11, SDF I, SEEPZ, Andheri (East),
**  MUMBAI - 400 096.
**  INDIA
**
**  Copyright (c) 1995 - 2009 by
**  Oracle Financial Services Software Limited .
**
**  Written by          : Kanakaraj P
**  Date of Creation    : 09-Dec-2008
**  Purpose             : 9NT876 JFAM2.0 - Loging the SA Generation details while EOD Batch

**  Changed by          : Thomas Samuel
**  Date of Creation    : 04-Mar-2009
**  Purpose             : 9NT876 JFAM2.0  ITR2#113
**  Changed by          : P.Balaji
**  Date of Creation    : 21-Jul-2009
**  Purpose             : 9NT1257 JFAM3.0  UAT 287

**  Changed by          : Karthik
**  Date of Creation    : 24-July-2017
**  Purpose             : HSBC R4 DEVELOPMENT

***************************************************************************************************************************/

/*
logtype = R - Reminder letter
logtype = C - Confirmation letter
*/

  tUnitholderID    UNITHOLDERTBL_CUSTOM.UNITHOLDERID%TYPE;
  ipSAExpNotificatDays  PARAMSTBL.PARAMVALUE%TYPE;
  ipSAExpiryDays   PARAMSTBL.PARAMVALUE%TYPE;
  tNextWorkingDate SYSPARAMTBL.DATETOMORROW%TYPE;
  tErrorCode       SPRESULTTBL.ERRORCODE%TYPE;
  tDescription     SPRESULTTBL.DESCRIPTION%TYPE;
  excep EXCEPTION;
  pkgerror spresulttbl%rowtype;
  v_remcnt			INTEGER;
  --Harish@UAT/970 Changes 29-APR-20 Starts
	exp_inserthistoryrecs       Exception;
	PKGERRORMESSAGE         SPRESULTTBL.DESCRIPTION%TYPE;
	PKGERRORCODE            SPRESULTTBL.ERRORCODE%TYPE;
	PKGERRORTABLE           SPRESULTTBL.TABLENAME%TYPE;
  --Harish@UAT/970 Changes 29-APR-20 Ends
  CURSOR CUR_UHINFO IS
    SELECT A.*
     --Rajesh JFAM8.2 Live/1155 Start
	 /*
	 Excluding Pending closure and Closed accounts from this activity
	 FROM UNITHOLDERTBL_CUSTOM
	 WHERE AUTH_STAT = 'A' AND STANDINGAUTHORITY IN ('N', 'T');
	 */
	 FROM UNITHOLDERTBL_CUSTOM A, UNITHOLDERTBL B
	 WHERE A.Unitholderid = B.Unitholderid
	 and B.AUTH_STAT = 'A' AND A.STANDINGAUTHORITY IN ('N', 'T') and not exists
	 (SELECT 1 FROM UNITHOLDERTBL WHERE Unitholderid = A.unitholderid and NVL(TYPECLOSED,'N') <> 'N' AND AUTH_STAT='A');
	 --Rajesh JFAM8.2 Live/1155 End

  --Harish@UAT/970 Changes 29-APR-20 Starts
  --Changed IsDebug.WriteLine to dbg in this entire procedure so that it will be easy to investigate from debug logs.
	PROCEDURE DBG(P_MSG VARCHAR2)  IS
	L_MSG     VARCHAR2(32767);
	BEGIN
	L_MSG := 'spEODSABatch_Custom ==> '||P_MSG;
	--DEBUG.PR_DEBUG('CV' ,L_MSG);
	IsDebug.WriteLine(l_msg);
	END DBG;  
  --Harish@UAT/970 Changes 29-APR-20 Ends
  
PROCEDURE spInsert(pUnitholderID UNITHOLDERTBL_CUSTOM.UNITHOLDERID%TYPE,
                     pSAEXPIRYDATE UNITHOLDERTBL_CUSTOM.SAEXPIRYDATE%TYPE,
                     plogtype      UHSADetailsTbl_CUSTOM.Logtype%TYPE) IS
BEGIN

--Harish@UAT/970 Changes 29-APR-20 Starts
SavePoint EODSABATCHSAVEPOINT;
--Harish@UAT/970 Changes 29-APR-20 Ends
	  dbg('Going to insert UHSADetailsTbl_CUSTOM-->'||tUnitholderID);

      INSERT INTO UHSADetailsTbl_CUSTOM
        (unitholderid,firstname,middlename,lastname,saexpirydate,logdate,
         logtype,addressline1,addressline2,addressline3,addressline4,zipcode,
         country,telephone1,telephone2,cellphonenumber,fax,email,contactperson)
       SELECT
           U.UNITHOLDERID,U.FIRSTNAME,U.MIDDLENAME,U.LASTNAME,pSAEXPIRYDATE,ipAppDate,
           plogtype,UHCON.ADDRESSLINE1,UHCON.ADDRESSLINE2,UHCON.ADDRESSLINE3,UHCON.ADDRESSLINE4,UHCON.ZIPCODE,
           UHCON.COUNTRY,UHCON.TELEPHONE1,UHCON.TELEPHONE2,UHCON.CELLPHONENUMBER,UHCON.FAX,UHCON.EMAIL,UHCON.CONTACTPERSON
       FROM UNITHOLDERTBL U, UHCONTACTINFOTBL UHCON, UNITHOLDERTBL_CUSTOM A
       WHERE U.UNITHOLDERID = UHCON.UNITHOLDERID
	   and u.UNITHOLDERID = A.UNITHOLDERID
        AND U.AUTH_STAT = 'A'
        AND UHCON.UNITHOLDERID = pUnitholderID
      --AND UHCON.AUTH_STAT = 'A'
        AND UHCON.ADDRESSTYPE ='CO';

	   dbg('Inserted into UHSADetailsTbl_CUSTOM-->'||pUnitholderID);
	   dbg('Going to inser UHSABANKDETAILSTBL_CUSTOM-->'||pUnitholderID);
	  
        INSERT INTO UHSABANKDETAILSTBL_CUSTOM
          (unitholderid,saexpirydate,bankcode,branchcode,accounttype,
           accountnumber,accountname,accountcurrency,defaultdetails,directdebitapplicable,
           fundid,transactiontype,uhbiccode,swiftformat,bankcharged,
           beneficiary,beneficiaryadd1,beneficiaryadd2,beneficiaryadd3,beneficiarybiccode,
           beneficiaryacctno,beneficiarycode,beneficiaryinfo,intermediary,intermediaryadd1,
           intermediaryadd2,intermediaryadd3,intermediarybiccode,intermediaryacctno,intermediarycode,
           intermediaryinfo,furthercreditname,furthercreditacctno,reference1,reference2,
           accountcategory,initials,lastname,identificationtype,identificationnumber,
           status,relationship,paymentmode)
         SELECT
            UB.UNITHOLDERID,pSAEXPIRYDATE,UB.BANKCODE,UB.BRANCHCODE,UB.ACCOUNTTYPE,
            UB.ACCOUNTNUMBER,UB.ACCOUNTNAME,UB.ACCOUNTCURRENCY,UB.DEFAULTDETAILS,UB.DIRECTDEBITAPPLICABLE,
            UB.FUNDID,UB.TRANSACTIONTYPE,UB.UHBICCODE,UB.SWIFTFORMAT,UB.BANKCHARGED,
            UB.BENEFICIARY,UB.BENEFICIARYADD1,UB.BENEFICIARYADD2,UB.BENEFICIARYADD3,UB.BENEFICIARYBICCODE,
            UB.BENEFICIARYACCTNO,UB.BENEFICIARYCODE,UB.BENEFICIARYINFO,UB.INTERMEDIARY,UB.INTERMEDIARYADD1,
            --FCIS 8.2 JFAM 3.0 9NT1257 P.Balaji 21-Jul-2009 UAT 287 Start
            --Pavan@JFAM2.0 UAT/287 Starts on 9-Jul-2009
            --UB.INTERMEDIARYADD2,UB.INTERMEDIARYADD3,UB.BENEFICIARYBICCODE,UB.BENEFICIARYACCTNO,UB.INTERMEDIARYCODE,
            UB.INTERMEDIARYADD2,UB.INTERMEDIARYADD3,UB.INTERMEDIARYBICCODE,UB.INTERMEDIARYACCTNO,UB.INTERMEDIARYCODE,
            --Pavan@JFAM2.0 UAT/287 Ends on 9-Jul-2009
            --FCIS 8.2 JFAM 3.0 9NT1257 P.Balaji 21-Jul-2009 UAT 287 End
            UB.INTERMEDIARYINFO,UB.FURTHERCREDITNAME,UB.FURTHERCREDITACCTNO,UB.REFERENCE1,UB.REFERENCE2,
            UB.ACCOUNTCATEGORY,UB.INITIALS,UB.LASTNAME,UB.IDENTIFICATIONTYPE,UB.IDENTIFICATIONNUMBER,
            UB.STATUS,UB.RELATIONSHIP,UBC.SUBPAYMENTMODE--,UB.PAYMENTMODE
        FROM UHBANKDETAILSTBL UB, UNITHOLDERTBL U, UHBANKPAYMENTMODETBL_CUSTOM UBC
        WHERE UB.UNITHOLDERID = U.UNITHOLDERID
		AND UB.UNITHOLDERID = UBC.UNITHOLDERID
		AND UB.BANKCODE = UBC.BANKCODE
		AND UB.BRANCHCODE = UBC.BRANCHCODE
		AND UB.ACCOUNTTYPE = UBC.ACCOUNTTYPE
		AND UB.ACCOUNTCURRENCY = UBC.ACCOUNTCURRENCY		
		AND UB.ACCOUNTNUMBER = UBC.ACCOUNTNUMBER		
		AND U.AUTH_STAT = 'A'
        AND UB.UNITHOLDERID = pUnitholderID;
        dbg('Inserted into UHSABANKDETAILSTBL_CUSTOM-->'||pUnitholderID);

      --UPDATE THE SA EFFECTIVE AND SA EXPIRY DATE IN UH SA TABLES
      dbg('tlogtype-->'||plogtype);
      IF plogtype = 'C' THEN
        dbg('Going to update Bcs tlogtype-->'||plogtype);
        dbg('ipSAExpiryDays-->'||ipSAExpiryDays);
        UPDATE UNITHOLDERTBL_CUSTOM  --uhinfotbl
           SET SAEFFECTIVEDATE = SAEXPIRYDATE + 1
                --FCIS 8.2.JFAM.2.0  ITR2#113 - 9NT876 -  Thomas Samuel on 04-MAR-2009 -start
               --SAEXPIRYDATE    = ADD_MONTHS(SAEFFECTIVEDATE, ipSAExpiryDays)
               --FCIS 8.2.JFAM.2.0  ITR2#113 - 9NT876 -  Thomas Samuel on 04-MAR-2009 -end
         WHERE UNITHOLDERID = pUnitholderID;
        --FCIS 8.2.JFAM.2.0  ITR2#113 - 9NT876 -  Thomas Samuel on 04-MAR-2009 -start
        UPDATE UNITHOLDERTBL_CUSTOM
           SET SAEXPIRYDATE    = SAEFFECTIVEDATE + ipSAExpiryDays
         WHERE UNITHOLDERID = pUnitholderID;
         --FCIS 8.2.JFAM.2.0  ITR2#113 - 9NT876 -  Thomas Samuel on 04-MAR-2009 -end
        dbg('Updated');

		--Harish@UAT/970 Changes 29-APR-20 Starts
		--During EOD activity of SA expiry date auto renewal, we are not updating UNITHOLDERTBL. 
		--Due to this the corresponding trigger is not fired and it isn’t picked up for ASTRA extraction. 
		--Fixed the same issue and also commented the unused variables and exception handling in the procedure.
		
		dbg('OFSHK Update on UH for ASTRA extraction');
		dbg('OFSHK pUnitholderID--> '||pUnitholderID);
		dbg('OFSHK ipAppDate--> '||ipAppDate);
		
		DBG('OFSHK Process of Inserting all the current records for The Unitholder: '||pUnitholderID||' to its history table Starts');
		pkgunitholderdal.inserthistoryrecs(pUnitholderID,false,pkgerrorcode,pkgerrortable,pkgerrormessage);
		DBG('OFSHK Process of Inserting all the current records for The Unitholder: '||pUnitholderID||' to its history table Ends');
		
		IF PKGERRORCODE = 'I-SUCCESS' THEN
		
			UPDATE UNITHOLDERTBL K
			   SET K.MAKER_ID = 'SYSTEM',
			   -- TAO J2EE :: Khushi :: GDTA-16223 :: 02-Jul-2025 :: Starts
				   /*K.MAKER_DT_STAMP = ipAppDate,
				   K.CHECKER_ID = 'SYSTEM',
				   K.CHECKER_DT_STAMP = ipAppDate*/
				   K.MAKER_DT_STAMP = FN_MNTSTAMP,
				   K.CHECKER_ID = 'SYSTEM',
				   K.CHECKER_DT_STAMP = FN_MNTSTAMP
			   -- TAO J2EE :: Khushi :: GDTA-16223 :: 02-Jul-2025 :: Ends
				   --Harish@UAT/1018 Changes 01-JUN-20 Starts
				   --This change is to increment the mod number as we are inserting the data into history table.
				   --Commented the below since MOD_NO should be in sync with STTB_RECORD_MASTER.
				   --,K.MOD_NO = K.MOD_NO + 1
				   --Harish@UAT/1018 Changes 01-JUN-20 Ends
			 WHERE UNITHOLDERID = pUnitholderID;	
			 DBG('OFSHK Successfully updated UNITHOLDERID: '||pUnitholderID||' via EOD');
		ELSE		
		     DBG('OFSHK Inside EXP_INSERTHISTORYRECS exception. Failed to update the UNITHOLDERID: '||pUnitholderID||' via EOD');
			RAISE EXP_INSERTHISTORYRECS;
		END IF;
		--Harish@UAT/970 Changes 29-APR-20 Ends
		
        --Ramalingam JFAM8.2 Live/675 Starts
		--Harish@UAT/970 Changes 29-APR-20 Starts
		--Commenting the below as these variables are not used in this program.
        /*DECLARE
        	tMAKER_ID UNITHOLDERTBL.MAKER_ID%Type;
        	tMAKER_DT_STAMP UNITHOLDERTBL.MAKER_DT_STAMP%Type;
        	tCHECKER_ID UNITHOLDERTBL.CHECKER_ID%Type;
        	tCHECKER_DT_STAMP UNITHOLDERTBL.CHECKER_DT_STAMP%Type;
        	tCIFNUMBER UNITHOLDERTBL.CIFNUMBER%Type;
        	t_ErrorCode      SpResultTbl.ErrorCode%Type;
        	t_Errormsg       SpResultTbl.Description%Type;
        BEGIN

        	Select MAKER_ID, MAKER_DT_STAMP, CHECKER_ID, CHECKER_DT_STAMP, CIFNUMBER
        		INTO tMAKER_ID, tMAKER_DT_STAMP, tCHECKER_ID, tCHECKER_DT_STAMP, tCIFNUMBER
        	From UNITHOLDERTBL
        	where Unitholderid = pUnitholderID and Auth_Stat = 'A';*/
        --Harish@UAT/970 Changes 29-APR-20 Ends
		/* pkgExportCIFUH.spUHCIFInfoLogForInterface(pUnitholderID,
								'A',
								'C',
								'U',
								'N',
								tMAKER_ID,
								tMAKER_DT_STAMP,
								tCHECKER_ID,
								tCHECKER_DT_STAMP,
								tCIFNUMBER,
								'Y',
								t_ErrorCode,
								t_Errormsg); */
		--Harish@UAT/970 Changes 29-APR-20 Starts
		--Commenting the below as these variables are not used in this program.								
		--END;
		--Harish@UAT/970 Changes 29-APR-20 Ends
        --Ramalingam JFAM8.2 Live/675 Ends
      END IF;

  EXCEPTION
	--Harish@UAT/970 Changes 29-APR-20 Starts
		  WHEN EXP_INSERTHISTORYRECS THEN
			ROLLBACK TO EODSABATCHSAVEPOINT;
			DBG('OFSHK Updation for the UNITHOLDERID: '||pUnitholderID||' has failed due to below reason');
			DBG(SQLERRM);
			SPINSERTRESULTTBL('E-INSERT',PKGERRORTABLE,PKGERRORMESSAGE,'spEODSABatch_CUSTOM',IPKEYSTRING,20043);
			COMMIT;
			RETURN;
	--Harish@UAT/970 Changes 29-APR-20 Starts	  
           WHEN OTHERS THEN
           dbg('Exception --->'||sqlerrm);
           raise excep;		
END spInsert;
  --END PROCEDURE spInsert
  --Main procedure starts here
BEGIN

  --GETING THE NEXT WORKING DATE
  dbg('In spEodBatch  UH SA Reminder and Confirm Generation');
  dbg('Going to call--> Spfmggetnextworkdate');
  Spfmggetnextworkdate(ipAppDate,
                       1, --No.of Days
                       tNextWorkingDate,
                       tErrorCode,
                       tDescription,
                       ipModuleID,
                       'HKD',
                       'Y');
  IF tErrorCode <> 'I-SUCCESS' THEN
      RAISE excep;
  END IF;
  dbg('tNextWorkingDate---->'||tNextWorkingDate);


  --GETING THE SAREMINDERGEN VALUE FROM PARAMSTBL -
  --THIS IS NOTHING BUT THE DAYS BEFORE THE SAGENERATION EXP DATE
  BEGIN
    SELECT PARAMVALUE
      into ipSAExpNotificatDays
      FROM PARAMSTBL
     WHERE PARAMCODE = 'SAEXPNOTIFICATDAY'
     --FCIS 8.2 JFAM 3.0 9NT1257 P.Balaji 21-Jul-2009 UAT 287 Start
     And ParamLanguage = pkgGlobal.Language;
     --FCIS 8.2 JFAM 3.0 9NT1257 P.Balaji 21-Jul-2009 UAT 287 End
  dbg(' ipSAExpNotificatDays--'||ipSAExpNotificatDays);
  EXCEPTION
    WHEN OTHERS THEN
      RAISE excep;
  END;

  BEGIN
    SELECT PARAMVALUE
      into ipSAExpiryDays
      FROM PARAMSTBL
     WHERE PARAMCODE = 'SAEXPIRYDAYS'
     --FCIS 8.2 JFAM 3.0 9NT1257 P.Balaji 21-Jul-2009 UAT 287 Start
     And ParamLanguage = pkgGlobal.Language;
     --FCIS 8.2 JFAM 3.0 9NT1257 P.Balaji 21-Jul-2009 UAT 287 End
       dbg(' ipSAExpiryDays--'||ipSAExpiryDays);
  EXCEPTION
    WHEN OTHERS THEN
      RAISE excep;
  END;

  FOR I IN CUR_UHINFO LOOP
    tUnitholderID := I.UNITHOLDERID;
    dbg('Begin loop  I.UNITHOLDERID --->'||I.UNITHOLDERID);
    dbg('Begin loop  I.SAEXPIRYDATE --->'||I.SAEXPIRYDATE);
    --FCIS 8.2.JFAM.2.0  ITR2#119 - 9NT876 -  Remis on 06-MAR-2009 -start
    Begin
    	Select Count(1) into v_remcnt
    	From UHSADetailsTbl_CUSTOM
    	Where unitholderid = I.UNITHOLDERID
    	--Mohan Medasani JFAM8.2 LIVE/144-Start
    	--And logdate Between (I.SAEXPIRYDATE - ipSAExpNotificatDays) And I.SAEXPIRYDATE
    	And ( ( logdate Between (I.SAEXPIRYDATE - ipSAExpNotificatDays) And I.SAEXPIRYDATE ) OR ( SAEXPIRYDATE = I.SAEXPIRYDATE ) )
    	--Mohan Medasani JFAM8.2 LIVE/144-End
    	And logtype = 'R';
    	dbg('Select cnt UHSADetailsTbl_CUSTOM - v_remcnt ->'||v_remcnt);
    Exception
    	When Others Then
			dbg('Others Exception --->'||substr(sqlerrm, 1, 255));
			v_remcnt := 0;
    End;
    --IF (ipAppDate = (I.SAEXPIRYDATE - ipSAExpNotificatDays)) THEN
    IF (ipAppDate >= (I.SAEXPIRYDATE - ipSAExpNotificatDays)) And v_remcnt = 0 And ipAppDate < I.SAEXPIRYDATE THEN
    --FCIS 8.2.JFAM.2.0  ITR2#119 - 9NT876 -  Remis on 06-MAR-2009 -end
      dbg(' ipAppDate1-->'||ipAppDate);
      --Pavan@JFAM2.0 UAT/322 Starts on 22-Jul-2009
      IF NOT sfFmgIsHoliday(To_Char(ipAppDate,'dd/mm/yyyy'),'HKD','Y') THEN
      --Pavan@JFAM2.0 UAT/322 Ends on 22-Jul-2009
      	spInsert(tUnitholderID, I.SAEXPIRYDATE, 'R'); -- 'R' For reminder letter
      --Pavan@JFAM2.0 UAT/322 Starts on 22-Jul-2009
      END IF;
      --Pavan@JFAM2.0 UAT/322 Ends on 22-Jul-2009
    ELSIF (ipAppDate < (I.SAEXPIRYDATE - ipSAExpNotificatDays)) THEN
      IF (tNextWorkingDate > (I.SAEXPIRYDATE - ipSAExpNotificatDays)) THEN
            dbg(' ipAppDate2-->'||ipAppDate);
            --Pavan@JFAM2.0 UAT/322 Starts on 22-Jul-2009
			IF NOT sfFmgIsHoliday(To_Char(ipAppDate,'dd/mm/yyyy'),'HKD','Y') THEN
      		--Pavan@JFAM2.0 UAT/322 Ends on 22-Jul-2009
        		spInsert(tUnitholderID, I.SAEXPIRYDATE, 'R'); -- 'R' For reminder letter
        	--Pavan@JFAM2.0 UAT/322 Starts on 22-Jul-2009
      		END IF;
      		--Pavan@JFAM2.0 UAT/322 Ends on 22-Jul-2009
      END IF;
    --FCIS 8.2.JFAM.2.0  ITR2#119 - 9NT876 -  Thomas Samuel on 05-MAR-2009 -start
    --ELSIF (ipAppDate = I.SAEXPIRYDATE) THEN
    ELSIF (ipAppDate >= I.SAEXPIRYDATE) THEN
    --FCIS 8.2.JFAM.2.0  ITR2#119 - 9NT876 -  Thomas Samuel on 05-MAR-2009 -end
      dbg(' ipAppDate3-->'||ipAppDate);
      --Pavan@JFAM2.0 UAT/322 Starts on 22-Jul-2009
	  IF NOT sfFmgIsHoliday(To_Char(ipAppDate,'dd/mm/yyyy'),'HKD','Y') THEN
      --Pavan@JFAM2.0 UAT/322 Ends on 22-Jul-2009
      	spInsert(tUnitholderID, I.SAEXPIRYDATE, 'C'); --'C' For Confirmation letter
      --Pavan@JFAM2.0 UAT/322 Starts on 22-Jul-2009
	  END IF;
      --Pavan@JFAM2.0 UAT/322 Ends on 22-Jul-2009
    ELSIF (ipAppDate < I.SAEXPIRYDATE) THEN
      IF (tNextWorkingDate > I.SAEXPIRYDATE) THEN
        dbg(' ipAppDate4-->'||ipAppDate);
        	--Pavan@JFAM2.0 UAT/322 Starts on 22-Jul-2009
			IF NOT sfFmgIsHoliday(To_Char(ipAppDate,'dd/mm/yyyy'),'HKD','Y') THEN
      		--Pavan@JFAM2.0 UAT/322 Ends on 22-Jul-2009
        		spInsert(tUnitholderID, I.SAEXPIRYDATE, 'C'); --'C' For Confirmation letter
        	--Pavan@JFAM2.0 UAT/322 Starts on 22-Jul-2009
			END IF;
			--Pavan@JFAM2.0 UAT/322 Ends on 22-Jul-2009
      END IF;
    END IF;
  END LOOP;
dbg('Completed');
    --Prakash@JFAM2.0 - ITR1 - SCF#56 - Start
    spInsertResultTbl('I-SUCCESS',
                      '',
                      'Activity Completed',
                      'spEODSABatch_CUSTOM',
                      ipkeystring,
                      20056);
    --Prakash@JFAM2.0 - ITR1 - SCF#56 - End
  COMMIT;
  Return;
EXCEPTION
  WHEN excep THEN
    dbg('inside excep  ' || substr(sqlerrm, 1, 255));
    Rollback;
    pkgerror.errorcode   := 'E-SQLERR';
    pkgerror.tablename   := null;
    pkgerror.description := substr(sqlerrm, 1, 255);
    pkgerror.errornumber := 20054;
    --Prakash@JFAM2.0 - ITR1 - SCF#56 - Start
    spInsertResultTbl(pkgerror.errorcode,
                      '',
                      pkgerror.description,
                      'spEODSABatch_CUSTOM',
                      ipkeystring,
                      pkgerror.errornumber);
    --Prakash@JFAM2.0 - ITR1 - SCF#56 - End
    commit;
    Return;
  WHEN OTHERS THEN
    rollback;
    dbg('inside others  ' || substr(sqlerrm, 1, 255));
    pkgerror.errorcode   := 'E-SQLERR';
    pkgerror.tablename   := null;
    pkgerror.description := substr(sqlerrm, 1, 255);
    pkgerror.errornumber := 20054;
    spInsertResultTbl(pkgerror.errorcode,
                      '',
                      pkgerror.description,
                      'spEODSABatch_CUSTOM',
                      ipkeystring,
                      pkgerror.errornumber);
    commit;
    Return;
END spEODSABatch_CUSTOM;
/