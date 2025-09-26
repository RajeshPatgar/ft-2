CREATE OR REPLACE PROCEDURE spBulkSettleMonitor_custom(Proc_name	 		IN VARCHAR2,
													   Txn_number 			IN VARCHAR2,
													   Err_code  			IN VARCHAR2,
													   CalledFromOrInd  	IN VARCHAR2 DEFAULT NULL,
													   ErrTblCntorInscnt	IN NUMBER DEFAULT NULL,
													   --Aman :: GDTA-1825/HSSIS-32453 :: 15-Feb-2024:: STARTS
													   Payreferencenum		IN VARCHAR2 DEFAULT NULL
													   --Aman :: GDTA-1825/HSSIS-32453 :: 15-Feb-2024:: ENDS
													   )
IS
PRAGMA AUTONOMOUS_TRANSACTION;

l_cnt      				NUMBER;
tBulksubsettlogenabled 	ParamsTbl.ParamText%Type;

BEGIN

	BEGIN
		SELECT ParamText INTO tBulksubsettlogenabled FROM ParamsTbl
		WHERE ParamCode ='BULKSUBSETTLELOGENABLED'
		AND ParamLanguage =(SELECT LanguageCode FROM Langsupporttbl WHERE Defaultlang=1);
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
		tBulksubsettlogenabled :='N';
		WHEN OTHERS THEN
		tBulksubsettlogenabled :='N';
	END;
	
	IF NVL(tBulksubsettlogenabled,'N') ='Y' THEN
	
		SELECT count(*) INTO l_cnt FROM bulksubsettleupdlogtbl_custom 
		WHERE transactionnumber =Txn_number;
	
		IF l_cnt > 0 THEN

			INSERT INTO BulkSubMonitortbl_Custom(PROCEDURENAME,
												TRANSACTIONNUMBER,
												ERRORCODE,
												CALLEDFROMORIND,
												ERRTBLCNTORINSCNT,
												--Aman :: GDTA-1825/HSSIS-32453 :: 15-Feb-2024:: STARTS
												PAYREFNUM,
												--Aman :: GDTA-1825/HSSIS-32453 :: 15-Feb-2024:: ENDS
												TIMESTAMP
												) VALUES
												(Proc_name,
												Txn_number,
												Err_code,
												CalledFromOrInd,
												ErrTblCntorInscnt,
												--Aman :: GDTA-1825/HSSIS-32453 :: 15-Feb-2024:: STARTS
												Payreferencenum,
												--Aman :: GDTA-1825/HSSIS-32453 :: 15-Feb-2024:: ENDS
												SYSTIMESTAMP);
		
			commit;
		END IF;
	END IF;

EXCEPTION 
	WHEN OTHERS THEN
		--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: Start
		--NULL;
		--Aman :: GDTA-1825/HSSIS-32453 :: 15-Feb-2024:: STARTS
		--DBMS_OUTPUT.PUT_LINE('Error is '||SQLERRM);
		DEBUG.PR_DEBUG('UT', 'Failed in spBulkSettleMonitor_custom');
		--Aman :: GDTA-1825/HSSIS-32453 :: 15-Feb-2024:: END
		--FCIS_14.7.0.0.0$HSBCMINT_Sonar Change  :: Chinmaya:: 14-feb-2024 :: End
END;
/