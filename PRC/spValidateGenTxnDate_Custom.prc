Create Or Replace Procedure spValidateGenTxnDate_Custom (ipTransactionDate IN 	Consolidatedtxntbl.TransactionDate%Type,
												ipActionCode		IN 	Varchar2,
												ipFundId	 		IN	Funddemographicstbl.FundId%type,
												ipFunction_Id		IN 	Varchar2,
												ipSource			IN 	Varchar2,
												opTransactiondate 	OUT Consolidatedtxntbl.TransactionDate%Type,
												opError      		OUT	SpResultTbl%ROWTYPE)
Is
/*------------------------------------------------------------------------------------------
	** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
	** Copyright Â© 1995 - 2020 Oracle and/or its affiliates.  All rights reserved.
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

	************************************************************************
	** Procedure Name         	: spValidateGenTxnDate_Custom 
	** Written by           	: Sujith M.G
	** Date of creation     	: 22-DEC-2022
	** Reason					: HSTA-2079


	HSTA-2079 is Extending the functionlity ([HSTA-1247 To auto derive transaction date if the date falls on fund holiday]) towards Switch and Transfer Trasnactions.
	In the Transaction detail Screen, if the transaction date happens to be a fund holiday, then the Transaction Date is shifted to the next working day upon clicking on Enrich Transaction. 
****************************************************************************/
	PKGERROR			SPRESULTTBL%ROWTYPE;
	OPHOLIDAY			NUMBER;
	OPPREVWORKDATE		DATE;
	OPNEXTWORKDATE		DATE;
	--FCIS_14.7.0.0.0$HSBCMINT :: PROD :: HSSIS-31898 :: Joseph R K :: 26-Oct-2023 :: Start
	--ROLLBACK HSSIS-31898 changes in custom as we have received Kernel fix for same
	--tFundSegment		FUNDPREFERENCEHDRTBL.SEGMENTID%TYPE; --FCIS_14.7.0.0.0$HSBCMINT :: PROD :: HSSIS-31898 :: Joseph R K :: 14-Sep-2023
	--FCIS_14.7.0.0.0$HSBCMINT :: PROD :: HSSIS-31898 :: Joseph R K :: 26-Oct-2023 :: End
	
	--Debug procedure
	PROCEDURE Dbg(p_msg VARCHAR2)  IS
		l_Msg	 VARCHAR2(32767);
	BEGIN
	  IF debug.pkg_debug_on <> 2 THEN
		 l_Msg := 'spValidateGenTxnDate_Custom  ==>'||p_Msg;
		 Debug.Pr_Debug('UT' ,l_Msg);
	  END IF;
	END Dbg;
	---	
	PROCEDURE Pr_Log_Error(p_Function_Id IN VARCHAR2, 
						p_Source VARCHAR2, 
						p_Err_Code VARCHAR2, 
						p_Err_Params VARCHAR2)
	IS
	BEGIN
		Cspks_Req_Utils.Pr_Log_Error(p_Source, 
									p_Function_Id, 
									p_Err_Code, 
									p_Err_Params);
	END Pr_Log_Error;
Begin
	Dbg('Begin spValidateGenTxnDate_Custom  ..... as part of HSTA-2079');
	Dbg('Before spValidateGenTxnDate_Custom  ~~~ opTransactiondate is .....'||opTransactiondate);
	Dbg('spValidateGenTxnDate_Custom  ~~~ ipTransactiondate is .....'||ipTransactiondate);
	Dbg('spValidateGenTxnDate_Custom  ~~~ ipActionCode is .....'||ipActionCode);
	Dbg('spValidateGenTxnDate_Custom  ~~~ ipFunction_Id is .....'||ipFunction_Id);
	Dbg('spValidateGenTxnDate_Custom  ~~~ ipFundId is .....'||ipFundId);
	Dbg('spValidateGenTxnDate_Custom  ~~~ ipSource is .....'||ipSource);	
	opTransactiondate := ipTransactionDate;
	IF ipActionCode IN ('NEW','ENRITXN') THEN
		SPFMGGETCALENDARDETAILS
			(ipTransactiondate
			,1
			,1
			,PKGGLOBAL.MODULEID
			,OPHOLIDAY
			,OPPREVWORKDATE
			,OPNEXTWORKDATE
			,PKGERROR.ERRORCODE
			,PKGERROR.DESCRIPTION
			,ipFundId
			,'F' );
		
		--FCIS_14.7.0.0.0$HSBCMINT :: PROD :: HSSIS-31898 :: Joseph R K :: 26-Oct-2023 :: Start
		--ROLLBACK HSSIS-31898 changes in custom as we have received Kernel fix for same
		/*	
		--FCIS_14.7.0.0.0$HSBCMINT :: PROD :: HSSIS-31898 :: Joseph R K :: 14-Sep-2023 :: Start
		--Emergency holiday fixes for E-TXNDATEHOLIDAY
		--This fix takes care of moving the transaction related dates from Frontend screen to next working date if there is Emergency holiday declared/maintained.
		--Without this fix, system derives PKGGLOBAL.SEGMENTID = 'FMG' which does not fetch the desired emergency holiday maintenance and system raises error (E-TXNDATEHOLIDAY) on transaction capture.
		Dbg('PKGERROR.ERRORCODE=>'||PKGERROR.ERRORCODE);
		Dbg('PKGGLOBAL.SEGMENTID=>'||PKGGLOBAL.SEGMENTID);
		Dbg('PKGGLOBAL.MODULEID=>'||PKGGLOBAL.MODULEID);
		Dbg('PKGGLOBAL.USERID=>'||PKGGLOBAL.USERID);

		BEGIN
			SELECT SEGMENTID
			INTO tFundSegment
			FROM FUNDPREFERENCEHDRTBL
			WHERE FUNDID = ipFundId;
		EXCEPTION
			WHEN OTHERS THEN
				tFundSegment := NULL;
		END;
		Dbg('tFundSegment=>'||tFundSegment);

		pkgGlobal.pr_init(ipModuleId => PKGGLOBAL.MODULEID, ipUserId => PKGGLOBAL.USERID, IPSEGMENTID => tFundSegment);
		
		Dbg('PKGGLOBAL.SEGMENTID_after=>'||PKGGLOBAL.SEGMENTID);
		Dbg('PKGERROR.ERRORCODE_after=>'||PKGERROR.ERRORCODE);
		--FCIS_14.7.0.0.0$HSBCMINT :: PROD :: HSSIS-31898 :: Joseph R K :: 14-Sep-2023 :: End
		*/
		--FCIS_14.7.0.0.0$HSBCMINT :: PROD :: HSSIS-31898 :: Joseph R K :: 26-Oct-2023 :: End
			
		DBG('BEFORE IF CONDITION ~'|| PKGERROR.ERRORCODE || 'OPHOLIDAY ' || OPHOLIDAY);
		IF PKGERROR.ERRORCODE = 'I-SUCCESS'  THEN
			IF OPHOLIDAY <> 0 AND NOT PKGEMERGENCYDAYPROCESS.SFCHECKEMERGENCYHOLIDAY(ipTransactiondate,'F',ipFundId) THEN
				opTransactiondate := OPNEXTWORKDATE;
				DBG('INSIDE IF CONDITION1 ~'|| opTransactiondate ||' ' || OPNEXTWORKDATE );
				pkgError.ErrorCode   := 'W-TXNDATEHOLIDAY';
				pkgError.Description := 'Transaction Date is fund holiday, So it is moved to next working day';
				pr_log_error(ipFunction_Id, ipSource, pkgError.Errorcode, NULL);
			END IF;
		ELSE
			opTransactiondate := OPNEXTWORKDATE;
			DBG('INSIDE IF CONDITION2 ~'|| opTransactiondate ||' ' || OPNEXTWORKDATE );
			pkgError.ErrorCode   := 'W-TXNDATEHOLIDAY';
			pkgError.Description := 'Transaction Date is fund holiday, So it is moved to next working day';
			pr_log_error(ipFunction_Id, ipSource, pkgError.Errorcode, NULL);
		END IF;
	END IF;
	Dbg('After spValidateGenTxnDate_Custom  ~~~ opTransactiondate is .....'||opTransactiondate);
	Dbg('End spValidateGenTxnDate_Custom  ..... as part of HSTA-2079');
Exception 
	When Others Then
		opTransactiondate := ipTransactionDate;
End spValidateGenTxnDate_Custom ;
/