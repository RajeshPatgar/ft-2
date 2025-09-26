CREATE OR REPLACE Procedure spFmgBulkFATCImportWrap_Custom
(
ipKeyString             IN      SPRESULTTBL.KEYSTRING%Type,
ipUserID                IN      USERPROFILETBL.USERID%Type,
ipAMCID                 IN      ENTITYTBL.ENTITYID%Type,
ipAgentCode             IN      AGENCYBRANCHTBL.AGENTCODE%Type,
ipBranchCode            IN      AGENCYBRANCHTBL.BRANCHCODE%Type,
ipTypeofData            IN      varchar2,
opErrorCode             OUT     SPRESULTTBL.ERRORCODE%Type,
opErrorMsg              OUT     SPRESULTTBL.DESCRIPTION%Type,
ipModuleID              IN      varchar2,
ipdupcheck             IN      varchar2 := 'N',
ipLangCode             IN      ParamsTbl.ParamLanguage%TYPE := '1033',
ipExecuteFlag          IN      varchar2 :='E',
ipMultiProcess         IN      varchar2 := 'N',
ipCommitFlag           IN      varchar2 := 'Y'
)

AS
d_AppDate       Date; -- Variable to Store the Current Date
v_Online        Sysparamtbl.OnlineStatus%Type;
v_ModuleID      ModuleProfileTbl.ModuleID%Type;
tErrorNumber    SPResultTbl.ErrorNumber%TYPE;
tEventReferenceNo   EventLogTbl.EventReferenceNumber%TYPE;
tJobType        ProcessLogTbl.JobType%Type;
blnNoData       Boolean:= False;
strJob          Varchar2(1000);
opjobnum        Number;

TYPE TypeArr IS TABLE OF varchar2(25);
arr_Types   TypeArr := TypeArr('UH','TXN','SI','IDS','TXNLOAD','FP','CBR','CWR','GLS','FUNDTEMP','ENT','CONVTXN','DEKAGL','CUSTRISK','BRK','UHD','HD','UHIRRF', 'AUTHREP', 'AGYBRBNKMAP', 'AMTBLKUNBLK','UHAC','CIFADDR','CIFFUNDMAP','CPMF','CHEQUEUL','FATCA','UOBSEG');
i_Cntr          INTEGER;

iPreEodTxn      INTEGER;
tBulkTxnCount   Number := 0;
tProcessorCount Number := 0;
TYPE TypeJobID IS TABLE OF NUMBER INDEX BY BINARY_INTEGER;
tJobIDs TypeJobID;
tCount  NUMBER := 0;
tAfsSpecific              ClientCtryTbl.FunctionApplicable%Type ;
tImportFileName              BulkImportLogTbl.ImportFileName%Type;
tProcessId					 BulkImportLogTbl.ProcessID%Type;
tImportFName				 BulkImportLogTbl.ImportFileName%Type;
tBERMUDASPECIFIC            Clientctrytbl.Functionapplicable%TYPE :=0;

PROCEDURE Dbg(p_msg VARCHAR2) IS
	l_Msg VARCHAR2(32767);
BEGIN
	l_Msg := 'spFmgBulkFATCImportWrap_Custom ==> '||p_Msg;
	Debug.Pr_Debug('UT' ,l_Msg);
END Dbg;
	
Function sfBulkImportLog(
ipProcessID         IN      BulkImportLogTbl.ProcessID%Type,
ipFileName          IN      BulkImportLogTbl.ImportFileName%Type,
ipBulkClientCode    IN      BulkClientDetailsTbl.BulkClientCode%Type,
ipTotalRecs         IN      INTEGER,
ipLTypeofData       IN      varchar2
) RETURN BOOLEAN
AS
/***********************************************************************************
FUNCTION            :   sfBulkImportLog
PURPOSE             :   This function will be called to Log the Processes into the
BulkImportLogTbl for each process picked up from the corresponding Bulkimport tables
by sfLogProcessIDs.
************************************************************************************/
iL_Cntr     Integer;

BEGIN
    BEGIN
        DBG('d_AppDate ' || d_AppDate);
        Select Max(ImportLogNo) into iL_Cntr
        From BulkImportLogTbl
        Where ImportFileName = ipFileName and ImportDate = d_AppDate;

        iL_Cntr := iL_Cntr + 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            iL_Cntr := 1;
        WHEN OTHERS THEN
            DBG('In when others of log number');
            opErrorCode := 'E-SQLERR';
            opErrorMsg := substr(sqlerrm,1,255);
            RETURN FALSE;
    END;

    DBG('After import log counter- i_Cntr ' || i_Cntr);
    DBG('ipAMCID=' || ipAMCID);
    Insert into BulkImportLogtbl
    (
    IMPORTFILENAME,
    IMPORTLOGNO,
    BULKCLIENTCODE,
    AMCID,
    AGENTCODE,
    BRANCHCODE,
    IMPORTOPTION,
    USERID,
    IMPORTDATE,
    NOOFRECORDSIMPORTED,
    NOOFRECORDSREJECTED,
    PROCESSID,
    PROCESSSTATUS,
    KEYSTRING--,
	--SERVERDATETIME
	)
    VALUES
    (
    ipFileName,
    NVL(iL_Cntr, 1),
    ipBulkClientCode,
    ipAMCID,
    ipAgentCode,
    ipBranchCode,
    ipLTypeofData,
    ipUserID,
    d_AppDate,
    ipTotalRecs,
    ipTotalRecs,
    ipProcessId,
    'U',
    ipKeyString
	--,sysdate
    );
    DBG('AFter insert into bulk import log table');
	--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sanjay Ajit :: FCIS14.4 Upgrade :: 14-Oct-2020 :: Starts
    --pkggenif.pktotalcount := ipTotalRecs;
	--pkggenif.pksuccesscount := 0;	--Vazeem@HSBC FCIS6.5 PROD/2537
	PkgUploadTransaction.pktotalcount := ipTotalRecs;
	PkgUploadTransaction.pksuccesscount := 0;	
	--FCIS_12.4.0.0.0$HSBCHK_R18 :: Sanjay Ajit :: FCIS14.4 Upgrade :: 14-Oct-2020 :: Ends
    RETURN True;
EXCEPTION
    WHEN OTHERS THEN
        DBG('In other exception of sfBulkImportlog');
        opErrorCode := 'E-SQLERR';
        opErrorMsg := substr(sqlerrm,1,255);
        Isdebug.writeline('opErrorMsg='||opErrorMsg);
        RETURN False;
END sfBulkImportLog;

Function sfFileDupCheck(
ipimportfilename       IN      varchar2,
ipimportoption         IN      varchar2
)
return boolean
as
begin
    select count(*) into tcount
    from bulkimportlogtbl
    where Upper(importfilename) = Upper(ipimportfilename)
    and importoption = ipimportoption;

    if tCount <> 0 then
        opErrorCode     := 'E-ALLREAYPROCESSED';
        opErrorMsg      := 'File Already Processed'    ;
        return false;
    end if;

return true;
exception
when no_data_found then
    opErrorCode      := 'E-NOTFOUND';
    opErrorMsg       := 'Data not found';
    return false;
when others then
    return false;
END sfFileDupCheck;

Function sfLogProcessIDs(
ipLTypeofData       IN      varchar2
)
RETURN BOOLEAN
AS
/***********************************************************************************
FUNCTION            :   sfLogProcessIDs
PURPOSE             :   This function will pick up all the Processes which are pending
to be processed/logged from the respective tables and call sfBulkImportLog to Log
then into BulkImportLogTbl.
************************************************************************************/
v_ProcessID             BulkImportLogTbl.ProcessID%Type;
CURSOR  c_FATCAData IS
   Select ProcessID,Count(*) TotalRecs
   From BULKFATCAUPLOADTBL_CUSTOM  A
   Where Not Exists
    (Select 1 From BulkImportLogTbl B
        Where B.ProcessID = A.ProcessID)
   Group by ProcessID
   ORDER BY ProcessID;
   
BEGIN
    SAVEPOINT LogProcess;
    v_ProcessID := '@$*';
    IF ipLTypeofData = 'FATCA' THEN
        DBG('In type of data FATCA');
	    FOR EachProcess IN c_FATCAData
	    LOOP
	        Isdebug.writeline('EachProcess.ProcessID  ' || EachProcess.ProcessID);

	        IF (v_ProcessID=EachProcess.ProcessID)
	            THEN
	            ROLLBACK TO LogProcess;
	            opErrorCode := 'E-DUPLICATEBULK';
	            opErrorMsg  := 'Duplicate data for ProcessID';
	            RETURN False;
	        ELSE
	            v_ProcessID := EachProcess.ProcessID;
	        END IF;

	        IF NOT sfBulkImportLog(EachProcess.ProcessID,
	                        'FATCA',
	                        'FATCA',
	                        EachProcess.TotalRecs,
	                        ipLTypeofData
	                        )
	        THEN
	            ROLLBACK TO LogProcess;
	            RETURN False;
	        END IF;
        END LOOP;	
    ELSE
        ROLLBACK TO LogProcess;
        opErrorCode := 'E-INVALIDINPUTTYPE';
        opErrorMsg := 'INVALID INPUT DATA TYPE';
        RETURN False;
    END IF;
    If Nvl(ipCommitFlag,'Y') = 'Y' Then
        COMMIT;
    End If;
    RETURN True;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO LogProcess;
        opErrorCode := 'E-SQLERR';
        opErrorMsg := substr(sqlerrm,1,255);
        DBG('In others  of logging  ' || opErrorMsg);
        RETURN False;
END sfLogProcessIDs;


FUNCTION sfProcess(
ipLTypeofData       varchar2
)
RETURN BOOLEAN
AS
CURSOR c_Processes(ipLTypeOfData VARCHAR2) IS
    Select ProcessID
    From BulkImportLogTbl
    Where ProcessStatus = 'I'
    AND ImportOption = ipLTypeOfData
    AND KEYSTRING = ipKeyString;

BEGIN
    DBG('Within sfProcess for data type ' || ipLTypeOfData);
    IF NOT sfLogProcessIDs(ipLTypeofData) THEN
        Isdebug.writeline('After sfProcessIds return false');
        Isdebug.writeline('Calling spFmgBulkErrorLog');
        spFmgBulkErrorLog(NULL,ipTypeOfData,opErrorCode,opErrorMsg,Nvl(ipCommitFlag,'Y'));
        RETURN False;
    END IF;

    -- Update BulkImportLogTbl for the Processes that will be Processed
    DBG('After sfProcessIds');
    BEGIN
        Update BulkImportLogTbl
        SET ProcessStatus = 'I'
        Where ProcessStatus = 'U'
        AND ImportOption = ipLTypeOfData
        AND KEYSTRING = ipKeyString;
        If Nvl(ipCommitFlag,'Y') = 'Y' Then
            COMMIT;
        End If;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
			--FCIS_12.4.0.0.0$HSBCHK_R18:: Sonar Fix :: Bidisha :: 23-Nov-2020 :: Starts
            --NULL;
			--FCIS_12.4.0.0.0$HSBCHK_R18:: Sonar Fix :: Bidisha :: 23-Nov-2020 :: Ends
            DBG('Update of bulk import log no data found');
            RETURN TRUE;
        WHEN OTHERS THEN
            opErrorCode := 'E-SQLERR';
            opErrorMsg := substr(sqlerrm,1,255);
            spFmgBulkErrorLog(NULL,ipTypeOfData,opErrorCode,opErrorMsg,Nvl(ipCommitFlag,'Y'));
            RETURN False;
    END;

    DBG('After update of bulkimport log to in process ' || ipLTypeOFDAta);
    
    DBG('Start process');	
    FOR EachProcess IN c_Processes(ipLTypeOfData) LOOP

        blnNoData := True;
        DBG('Within the processing loop for ' || ipLTypeofData);
        BEGIN
			If ipExecuteFlag = 'E' Then
	
				IF 	ipLTypeofData = 'FATCA' THEN
					pkgFATCAMaint_CUSTOM.spGTAPFATCAMaintenanceUpload(
									     EachProcess.ProcessID
									    ,ipKeyString
									    ,ipModuleID
									    ,ipCommitFlag
									);
                ELSE
                    opErrorCode := 'E-INVALIDPASSEDTYPE';
                    opErrorMsg := 'INVALID TYPE PASSED';
                    RETURN False;
                END IF;	
			ELSE
				IF 	ipLTypeofData = 'FATCA' THEN
					DBG('Calling pkgFATCAMaint_CUSTOM.spGTAPFATCAMaintenanceUpload');
					strJOB := 'BEGIN ' ||
						'pkgFATCAMaint_CUSTOM.spGTAPFATCAMaintenanceUpload(' ||
						'''' || EachProcess.ProcessID ||
						'''' || ','||
						'''' ||ipKeystring ||
						'''' ||',' ||
						'''' || ipModuleId ||
						'''' || '); End;';

					tJobType := 'BULKUPLOADFATCA';
				ELSE
                    opErrorCode := 'E-INVALIDPASSEDTYPE';
                    opErrorMsg := 'INVALID TYPE PASSED';
                    RETURN False;
                END IF;

                DBG('strJOB'||strJOB);
                DBG('tJobType'||tJobType);

                IF(ipMultiProcess = 'N')THEN    ----Pranesh/Binoy-08/09/2004-AOS Benchmarking
                    spCmnSubmitJob(ipKeystring,tJobType,ipUserID,ipModuleID,strJOB,opjobnum,opErrorCode,opErrorMsg,'N');

                    DBG('Job Submitted Successfully');
                END IF; 
			END IF;
				
		EXCEPTION
            WHEN OTHERS THEN
				IF(tJobIDs.COUNT>0)THEN
                    tJobIDs.DELETE;
                END IF;
                opErrorCode := 'E-SQLERR';
                opErrorMsg := substr(sqlerrm,1,255);
                DBG('When others of processing.....'  || opErrorMsg);
                spFmgBulkErrorLog(EachProcess.ProcessID,ipTypeOfData,opErrorCode,opErrorMsg,Nvl(ipCommitFlag,'Y'));
        END;
    END LOOP;	

    If Not blnNoData Then
        DBG('No data present for ' || ipLTypeOfDATA);
        Return TRUE;
    End If;
    BEGIN
        Update BulkImportLogTbl
        SET ProcessStatus = 'P'
        Where ProcessStatus = 'I'
        AND ImportOption = ipLTypeOfData
        AND KEYSTRING = ipKeyString;
        If Nvl(ipCommitFlag,'Y') = 'Y' Then
            COMMIT;
        End If;

    EXCEPTION
        WHEN OTHERS THEN
            opErrorCode := 'E-SQLERR';
            opErrorMsg := substr(sqlerrm,1,255);
            Isdebug.writeline('When others of updating of process status to P.....' || opErrorMsg);
            RETURN False;
    END;
    RETURN True;
EXCEPTION
    WHEN OTHERS THEN
        opErrorCode := 'E-SQLERR';
        opErrorMsg := substr(sqlerrm,1,255);
        DBG('When others of sfProcess.....'  || opErrorMsg);
        RETURN False;
END sfProcess;		
	
BEGIN
    BEGIN
        Select DateToday,OnlineStatus into d_AppDate,v_Online
        From Sysparamtbl
        WHERE FPKey = 'TAMF';
        
		D_APPDATE := FN_MNTSTAMP; 
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            opErrorCode := 'E-SQLERR';
            opErrorMsg := substr(sqlerrm,1,255);
            spInsertResultTbl(
                opErrorCode,
                '',
                opErrorMsg,
                'spFmgBulkImportWrapper',
                ipKeyString,
                20056);
            If Nvl(ipCommitFlag,'Y') = 'Y' Then
                COMMIT;
            End If;
            spFmgBulkErrorLog(NULL,ipTypeOfData,opErrorCode,opErrorMsg,Nvl(ipCommitFlag,'Y'));
            spInsertEventLogTbl('BE00005',ipAgentCode,ipBranchCode,ipAMCID,'FMG',sfGetLocalTime(ipModuleID),'Bulk',opErrorCode,tErrorNumber,opErrorMsg,tEventReferenceNo,Nvl(ipCommitFlag,'Y'));
            RETURN;
    END;
   --AFS Retro Hari@Blore 28/11/2005(Sudhakar@AFS-UAT5.5/431 on 04-Sep-2004 Start    )
   tAfsSpecific :=0;
   spCmnCheckClientCtry('AFSSPECIFIC',tAfsSpecific,ipModuleID);
   If tAfsSpecific =0 Then	
	   IF v_Online <> 'O' THEN
			spCmnCheckClientCtry('PREEODTXN',iPreEodTxn,ipModuleID);
			If (iPreEodTxn = 0 Or ipTypeofData <> 'TXN') Then
				Isdebug.writeline('System is not online');
				opErrorCode := 'E-ONLINE';
				opErrorMsg := 'System is not online';
				spInsertResultTbl(
					opErrorCode,
					'',
					opErrorMsg,
					'spFmgBulkImportWrapper',
					ipKeyString,
					20056);
				If Nvl(ipCommitFlag,'Y') = 'Y' Then
					COMMIT;
				End If;
				spFmgBulkErrorLog(NULL,ipTypeOfData,opErrorCode,opErrorMsg,Nvl(ipCommitFlag,'Y'));
				spInsertEventLogTbl('BE00005',ipAgentCode,ipBranchCode,ipAMCID,'FMG',sfGetLocalTime(ipModuleID),'Bulk',opErrorCode,tErrorNumber,opErrorMsg,tEventReferenceNo,Nvl(ipCommitFlag,'Y'));
				RETURN;
			End If;
		END IF;
   --AFS Retro Hari@Blore 28/11/2005(Sudhakar@AFS-UAT5.5/431 on 04-Sep-2004 Start       )
   End if;  
   V_MODULEID := IPMODULEID;
	IF ipTypeofData = 'FATCA' THEN
        IF NOT sfProcess('FATCA') THEN
            spInsertResultTbl(
                opErrorCode,
                '',
                opErrorMsg,
                'spFmgBulkImportWrapper',
                ipKeyString,
                20056);
            If Nvl(ipCommitFlag,'Y') = 'Y' Then
                COMMIT;
            End If;
            RETURN;
        END IF;
        spInsertEventLogTbl('BE00004',
                    ipAgentCode,
                    ipBranchCode,
                    ipAMCID,
                    v_ModuleID,
                    d_AppDate,          --ipMakerDate
                    'Bulk',             --ipMakerID
                    opErrorCode,
                    tErrorNumber,
                    --Srikanth, FCIS 5.6 Interfaces, 16-Apr-2004, Start
                    --opErrorMsg);
                    opErrorMsg,
                    tEventReferenceNo
                    ,Nvl(ipCommitFlag,'Y') --Added By Raman on 07-12-2005 For FCIS6.2-9NT367-Commit Flag Functionality
                    );
                    --Srikanth, FCIS 5.6 Interfaces, 16-Apr-2004, End



        IF opErrorCode <> 'I-SUCCESS' THEN

            spInsertResultTbl(opErrorCode
                        ,'EventLogTbl'
                        ,opErrorMsg
                        ,'spRaiseEvent'
                        ,ipKeyString
                        ,tErrorNumber
                        );
                --Raman Starts Changes on 05-Dec-2005 For FCIS6.2-9NT367-Introduced Commit Flag Functionality
                --COMMIT;
                If Nvl(ipCommitFlag,'Y') = 'Y' Then
                    COMMIT;
                End If;
                --Raman Ends Changes on 05-Dec-2005 For FCIS6.2-9NT367-Introduced Commit Flag Functionality
                RETURN;
        END IF;
	ELSE
        DBG('In non-FATCA data ...');
        FOR i_Cntr IN 2 .. arr_Types.LAST
        LOOP
            IF ipTypeofData = arr_Types(i_Cntr) Then        --Vazeem@HSBC FCIS6.5 PROD/2537
                Isdebug.writeline('************************************************');
                Isdebug.writeline('arr_Types.LAST    ' || arr_Types.LAST);
                Isdebug.writeline('i_Cntr  ' || i_Cntr);
                Isdebug.writeline('Calling sfProcess for ' || arr_Types(i_Cntr));
                IF NOT sfProcess(arr_Types(i_Cntr)) THEN
                    spInsertResultTbl(
                        opErrorCode,
                        '',
                        opErrorMsg,
                        'spFmgBulkImportWrapper',
                        ipKeyString,
                        20056);
                    If Nvl(ipCommitFlag,'Y') = 'Y' Then
                        COMMIT;
                    End If;
                    RETURN;
                END IF;
                EXIT;
                Isdebug.writeline('After one record looping for ' || arr_Types(i_Cntr));
                Isdebug.writeline('************************************************');
            End If;    --Vazeem@HSBC FCIS6.5 PROD/2537
        END LOOP;	
	END IF;	
    If ipExecuteFlag = 'E' Then
        spFmgBulkErrorLog(NULL,ipTypeOfData,opErrorCode,opErrorMsg,Nvl(ipCommitFlag,'Y'));
    End If;	
    spInsertEventLogTbl('BE00005',
                        ipAgentCode,
                        ipBranchCode,
                        ipAMCID,
                        v_ModuleID,
                        d_AppDate,          --ipMakerDate
                        'Bulk',             --ipMakerID
                        opErrorCode,
                        tErrorNumber,
                       opErrorMsg,
                       tEventReferenceNo
                       ,Nvl(ipCommitFlag,'Y') 
                       );


    IF opErrorCode <> 'I-SUCCESS' THEN

			spInsertResultTbl(opErrorCode
                        ,'EventLogTbl'
                        ,opErrorMsg
                        ,'spRaiseEvent'
                        ,ipKeyString
                        ,tErrorNumber
                    );

            If Nvl(ipCommitFlag,'Y') = 'Y' Then
                COMMIT;
            End If;
            RETURN;
    END IF;

	
EXCEPTION
    WHEN OTHERS THEN
        opErrorCode := 'E-SQLERR';
        opErrorMsg := substr(sqlerrm,1,255);
        If Nvl(ipCommitFlag,'Y') = 'Y' Then
            ROLLBACK;
        End If;
        spInsertResultTbl(
            opErrorCode,
            '',
            opErrorMsg,
            'spFmgBulkImportWrapper',
            ipKeyString,
            20056);
            If Nvl(ipCommitFlag,'Y') = 'Y' Then
                COMMIT;
            End If;
            spFmgBulkErrorLog(NULL,ipTypeOfData,opErrorCode,opErrorMsg,Nvl(ipCommitFlag,'Y'));
            spInsertEventLogTbl('BE00005',ipAgentCode,ipBranchCode,ipAMCID,'FMG',sfGetLocalTime(ipModuleID),'Bulk',opErrorCode,tErrorNumber,opErrorMsg,tEventReferenceNo,Nvl(ipCommitFlag,'Y'));
END spFmgBulkFATCImportWrap_Custom;   
/