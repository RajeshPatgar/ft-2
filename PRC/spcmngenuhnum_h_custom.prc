CREATE OR REPLACE PROCEDURE spcmngenuhnum_h_custom(ipAMCID            IN VARCHAR2,
                                                 ipAgentcode        IN AgentTbl.AgentCode%TYPE,
                                                 ipBranchCode       IN AgencyBranchTbl.BranchCode%TYPE,
                                                 opErrorCode        OUT VARCHAR2,
                                                 opErrorAddMsg      OUT VARCHAR2,
                                                 opErrorNumber      OUT NUMBER,
                                                 opUnitHolderNumber OUT VARCHAR2,
                                                 ipModuleId         IN VARCHAR2,
                                                 ipUHAccountType    IN UnitHolderInfoTbl.UHAccountType%TYPE DEFAULT NULL, --AG/PWT-UT/008 31/12/2004
												 ipInvestorPref	    IN unitholdertbl_custom.inverstorpreferences%TYPE DEFAULT NULL --FCIS_12.5.0.0.0$HSBCHK_R5
                                                 )
/*------------------------------------------------------------------------------------------
    ** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
    ** Copyright © 2016  Oracle and/or its affiliates.  All rights reserved.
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
    
    **  Last Modified By    : Vazeem
    **  Last modified on    : 09-Feb-2016
    ------------------------------------------------------------------------------------------
*/

 AS

    zChkDigit          VARCHAR2(2);
    tLastSerialNumber  NUMBER;
    tCheckDigit        NUMBER;
    tUHGenerationLogic NUMBER;
    gERROR             NUMBER;
    gROWCOUNT          NUMBER;
    x                  NUMBER;
    tUnitHolderNumber  VARCHAR2(12);
    x1                 NUMBER;
    x2                 NUMBER;
    x3                 NUMBER;
    x4                 NUMBER;
    x5                 NUMBER;
    amcid              VARCHAR2(6); /* Vinay 3-6 */
    tLeadingZeros VARCHAR2(6);
    L_TANK        SMTB_MENU.tank_modifications%TYPE; -- 9NT1440 - FCIS 9.2 to maint
    agentcode  AgentTbl.AgentCode%TYPE; --varchar2(3);
    branchcode AgencyBranchTbl.branchCode%TYPE; --varchar2(3);

    chkdigit     VARCHAR2(2);
    errornumber  NUMBER;
    errormessage VARCHAR2(255);
    tDistributorInstallation DefaultsTbl.DistributorInstallation%TYPE;
    MandatoryDataErr EXCEPTION;
    --Start Sai Kumar FCIS6.2 HSBC related changes on 28-Dec-2005.
    tMultiAMCDIST CLIENTCTRYTBL.FUNCTIONAPPLICABLE%TYPE := 0;
    --END Sai Kumar FCIS6.2 HSBC related changes on 28-Dec-2005

    -- Dinesh HSBC CR-2541 Changes Start
    tNewUHid CLIENTCTRYTBL.FUNCTIONAPPLICABLE%TYPE := 0;
    tCount   NUMBER := 0;
    -- Dinesh HSBC CR-2541 Changes End
    --Start Gayatri, Added this for UnitHolder id generation for HSBC Enhancement on 05-Apr-2006
    tDefaultCountry      DefaultsTbl.DefaultCountry%TYPE;
    tInstalledEntityType FCISInstalledEntityTbl.Installedentitytype%TYPE;
    tInstalledEntityId   FCISInstalledEntityTbl.Installedentityid%TYPE;
    tSeqAsciiValue       NUMBER;
    tSequenceType        EntityBaseTbl.SequenceType%TYPE;
    --End Gayatri, Added this for UnitHolder id generation for HSBC Enhancement on 05-Apr-2006
    --Harini @HSBC-GTAP FCIS 6.5 Multiple Distribuor Segments Start
    tUOBD NUMBER := 0;
    --Harini @HSBC-GTAP FCIS 6.5 Multiple Distribuor Segments End 
    --Remis FCIS8.5 UH Revamping Start
    pkgLastBranchCode AgencyBranchTbl.BranchCode%TYPE := '####';
    pkgLastLogic      EntityAddInfoTbl.OtherInfo1%TYPE := '#';
    --Remis FCIS8.5 UH Revamping Ends

    LINSTALLEDENTITYID   fcisinstalledentitytbl.INSTALLEDENTITYID%TYPE;
    LINSTALLEDENTITYTYPE fcisinstalledentitytbl.INSTALLEDENTITYTYPE%TYPE;
    tpErrorCode  ertb_msgs.err_code%type;--manisha jha
    tErrorAddMsg ertb_msgs.message%type;--manisha jha
	----FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanmay :: BS_HK_LOGIC Variables added::Starts
	L_ACCOUNT_NO       VARCHAR2(20);
	tBSCheckDigit        VARCHAR2(2);
	tUHNumber		   UNITHOLDERTBL.UNITHOLDERID%TYPE;
	L_CHKDIGIT         NUMBER;
	L_INVESTORPREF	   UNITHOLDERTBL_CUSTOM.INVERSTORPREFERENCES%TYPE;
	----FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanmay :: BS_HK_LOGIC Variables added::ENDS
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA-5582:: Sahana :: 30-Jul-2021:Starts
	tprefixvalue		Varchar2(255);
	tPrefixCount   			NUMBER := 0;
	--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA-5582:: Sahana :: 30-Jul-2021:Ends
	
    PROCEDURE DBG(P_MSG VARCHAR2) IS
        L_MSG VARCHAR2(32767);
    BEGIN
        L_MSG := 'spcmngenuhnum_h_custom ==>' || P_MSG;
        DEBUG.PR_DEBUG('UT', L_MSG);
    END DBG;

    FUNCTION ENTITYBASETBL_UPD(TLASTSERIALNUMBER ENTITYBASETBL.LASTSERIALNUMBER%TYPE,
                               IPBRANCHCODE      ENTITYBASETBL.ENTITYID%TYPE,
                               IPAGENTCODE       ENTITYBASETBL.PARENTENTITY%TYPE,
                               LENTITYTYPE       ENTITYBASETBL.ENTITYTYPE%TYPE) RETURN BOOLEAN IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        DBG('Came into AUTONOMOUS_TRANSACTION');
    
        UPDATE ENTITYBASETBL
           SET LASTSERIALNUMBER = TLASTSERIALNUMBER
         WHERE NVL(ENTITYID, '##') = NVL(UPPER(IPBRANCHCODE), '##')
           AND NVL(ENTITYTYPE, '##') = NVL(LENTITYTYPE, '##')
           AND NVL(PARENTENTITY, '##') = NVL(UPPER(IPAGENTCODE), '##')
           AND Once_Auth = 'Y'
           AND Record_Stat = 'O';
        COMMIT;
        RETURN TRUE;
    EXCEPTION
		WHEN NO_DATA_FOUND THEN
			Dbg('Inside no data found..');
            ROLLBACK;
            RETURN FALSE;
        WHEN OTHERS THEN
            ROLLBACK;
            RETURN FALSE;
    END;

    PROCEDURE spGenUHNumber AS
    BEGIN
        --9NT1440 - FCIS 9.2 to maint
        DBG('L_TANK :' || L_TANK);
        IF ipModuleID IS NULL OR ipAgentCode IS NULL OR ipBranchCode IS NULL THEN
            dbg('ModuleID, AgentCode, BranchCode cannot be NULL.');
            --start Bhaskar Akkubhotlu Modified this for AJF/PWT/001 on 15th July 2004.
            opErrorCode   := 'E-MANDETAILS';
            opErrorAddMsg := 'AgentCode, BranchCode, ModuleID are Mandatory.';
            opErrorNumber := 90148;
            RETURN;
            --end Bhaskar Akkubhotlu Modified this for AJF/PWT/001 on 15th July 2004.
        END IF;
    
        --Remis FCIS8.5 UH Revamping Start
        --IF ipModuleId <> NVL(pkgUnitHolderBll.pkgLastBranchCode, '~') THEN
        IF ipModuleId <> NVL(pkgLastBranchCode, '~') THEN
            SELECT OtherInfo1
            --INTO pkgUnitHolderBll.pkgLastLogic
              INTO pkgLastLogic
              FROM EntityAddInfoTbl
             WHERE EntityID = ipBranchCode
               AND EntityType = 'N';
        
            --pkgUnitHolderBll.pkgLastBranchCode := ipBranchCode;
            pkgLastBranchCode := ipBranchCode;
        END IF;
        --Remis FCIS8.5 UH Revamping Ends
    
        --START Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 20-Aug-2004
        --SELECT LastSerialNumber INTO tLastSerialNumber FROM AgencyBranchTbl Where AgentCode = ipAgentCode AND BranchCode = ipBranchCode ;
        SELECT LastSerialNumber
          INTO tLastSerialNumber
          FROM ENTITYBASETBL
         WHERE ENTITYID = ipBranchCode
           AND ENTITYTYPE = 'N'
           AND PARENTENTITY = ipAgentCode;
    
        --END Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 20-Aug-2004
    
        dbg('tLastSerialNumber ' || tLastSerialNumber);
        --Remis FCIS8.5 UH Revamping Start
        --dbg('pkgUnitHolderBll.pkgLastLogic : ' || pkgUnitHolderBll.pkgLastLogic) ;
        dbg('pkgLastLogic : ' || pkgLastLogic);
    
        --IF   pkgUnitHolderBll.pkgLastLogic = '1'   THEN --Bay Agent
        IF pkgLastLogic = '1' THEN
            --Bay Agent
            --Remis FCIS8.5 UH Revamping Ends
            tLastSerialNumber := tLastSerialNumber + 1;
        
            IF tLastSerialNumber > 99999 THEN
                opErrorCode   := 'E-SNOEXCEED';
                opErrorAddMsg := 'Running Serial number exceeds the Maximum Limit.';
                dbg('BAY Agent''s Running Serail number > 99999 | ' || tLastSerialNumber);
                RETURN;
            END IF;
        
            branchCode        := SUBSTR(ipModuleID, 1, 3);
            tCheckDigit       := MOD(tLastSerialNumber, 10);
            tUnitHolderNumber := branchCode || '8' || LPAD(to_char(tLastSerialNumber), 5, '0') || tCheckDigit;
        
            --Remis FCIS8.5 UH Revamping Start
            --ELSIF pkgUnitHolderBll.pkgLastLogic = '2' THEN -- For Non-Bay Agents
        ELSIF pkgLastLogic = '2' THEN
            -- For Non-Bay Agents
            --Remis FCIS8.5 UH Revamping Ends
            tLastSerialNumber := tLastSerialNumber + 1;
        
            IF tLastSerialNumber > 9999 THEN
                opErrorCode   := 'E-SNOEXCEED';
                opErrorAddMsg := 'Running Serial number exceeds the Maximum Limit.';
                dbg('Non-BAY Agent''s Running Serial number > 9999 | ' || tLastSerialNumber);
                RETURN;
            END IF;
        
            agentCode   := SUBSTR(ipAgentCode, 1, 2);
            branchCode  := SUBSTR(ipModuleID, 1, 2);
            tCheckDigit := MOD(tLastSerialNumber, 10);
            tUnitHolderNumber := '9' || agentCode || branchCode || LPAD(to_char(tLastSerialNumber), 4, '0') || tCheckDigit;
        
        END IF;
    
        dbg('UnitHolderId : ' || tUnitHolderNumber);
    
        IF L_TANK <> 'Y' THEN
            --9NT1440 - FCIS 9.2 to maint
            UPDATE EntityBaseTbl
               SET LastSerialNumber = tLastSerialNumber
             WHERE EntityID = UPPER(ipBranchCode)
               AND Entitytype = 'N'
               AND ParentEntity = UPPER(ipAgentCode)
               AND Once_Auth = 'Y'
               AND Record_Stat = 'O';
        ELSE
            DBG('UPDATE DIDNT HAPPEN1');
            IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(IPBRANCHCODE), UPPER(IPAGENTCODE), 'N') THEN
                dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
            END IF;
        END IF;
        --9NT1440 - FCIS 9.2 to maint
    
        opErrorCode   := 'I-SUCCESS';
        opErrorNumber := 20056;
        opErrorAddMsg := '';
        --end Bhaskar Akkubhotlu modified this for AJF/PWT/001 on 15th July 2004.
    EXCEPTION
		WHEN NO_DATA_FOUND THEN
			DBg('Inside no data found..');
            opErrorCode   := 'E-SQLERR';
            opErrorAddMsg := SUBSTR(SQLERRM, 1, 255);
            NULL;
        WHEN OTHERS THEN
            opErrorCode   := 'E-SQLERR';
            opErrorAddMsg := SUBSTR(SQLERRM, 1, 255);
            NULL;
    END spGenUHNumber;
    --end Bhaskar Akkubhotlu Added this for AJF/PWT/001 on 13th July 2004.

BEGIN

    IF pkgClientCtryStructures.pkHSBCSpecific = 2 THEN
        spCmnCheckClientCtry('HSBCSPECIFIC', pkgClientCtryStructures.pkHSBCSpecific, ipModuleID);
    END IF;
    IF pkgClientCtryStructures.pkAFSSpecific = 2 THEN
        spCmnCheckClientCtry('AFSSPECIFIC', pkgClientCtryStructures.pkAFSSpecific, ipModuleID);
    END IF;
    
    spCmnCheckClientCtry('UHIDWITHAMCID',tNewUHid,ipModuleId);
    
    dbg('At the Start');

    BEGIN
        SELECT NVL(TANK_MODIFICATIONS, 'N') INTO L_TANK FROM SMTB_MENU WHERE FUNCTION_ID = 'UTDUH';
    EXCEPTION
		WHEN NO_DATA_FOUND THEN
			Dbg('Inside no data found...');
            L_TANK := 'N';
        WHEN OTHERS THEN
            L_TANK := 'N';
    END;
    dbg('L_TANK ' || L_TANK);

    --START Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 20-Aug-2004
    IF PkgUnitholderStruct.pkDistributorInstallation = 2 THEN
        IF pkgClientCtryStructures.pkAJFSpecific = 0 THEN
            SELECT DistributorInstallation
              INTO tDistributorInstallation
              FROM DefaultsTbl
            --TAMF replaced with ipModuleId
            --WHERE FPKey = 'TAMF';
             WHERE FPKey = ipModuleId;
        ELSE
            SELECT DECODE(InstalledEntityType, 'M', 0, 'D', 1) AS InstalledEntityType INTO tDistributorInstallation FROM FCISInstalledEntityTbl;
        END IF;
        --end Bhaskar Akkubhotlu Modified this for AJF/PWT/001 on 13th July 2004.
    
        PkgUnitholderStruct.pkDistributorInstallation := tDistributorInstallation;
    ELSE
        tDistributorInstallation := PkgUnitholderStruct.pkDistributorInstallation;
    END IF;

    dbg(tDistributorInstallation || ', amcid :: ' || ipAMCID);

    dbg('PkgUnitholderStruct.pkUHGenerationLogic ' || PkgUnitholderStruct.pkUHGenerationLogic);

    IF PkgUnitholderStruct.pkUHGenerationLogic = -10 THEN
 ----FCIS_12.4.0.0.0$HSBCHK_R5 :: Tanmay :: BS_HK_LOGIC  if logic is added

         BEGIN --praveen -HSBC 10.3 starts
			SELECT NVL(UHGenerationLogic,0)
				INTO tUHGenerationLogic
			FROM EntityTbl
				WHERE ENTITYID=ipAMCID
				AND ENTITYTYPE='M';

            EXCEPTION 
			WHEN NO_DATA_FOUND THEN
           tUHGenerationLogic:= 0;
		 END;
    dbg('tUHGenerationLogic ' || tUHGenerationLogic);

		IF tUHGenerationLogic NOT IN (-1,-2) THEN
		BEGIN
			SELECT UHGenerationLogic
			  INTO tUHGenerationLogic
			FROM EntityTbl
			  WHERE (EntityID, EntityType) = (SELECT INSTALLEDENTITYID, INSTALLEDENTITYTYPE FROM fcisinstalledentitytbl);
        --Balki/Binoy - HSBC 6.2 - End
            EXCEPTION 
			WHEN NO_DATA_FOUND THEN
			Dbg('Entered in tUHGenerationLogic no data');
           tUHGenerationLogic:= 0;
		 END;
		dbg('tUHGenerationLogic ' || tUHGenerationLogic);
		END IF;

			PkgUnitholderStruct.pkUHGenerationLogic := tUHGenerationLogic;
	ELSE
        tUHGenerationLogic := PkgUnitholderStruct.pkUHGenerationLogic;
    END IF;
    --END Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 20-Aug-2004

    --Balki - HSBC 6.2 - Start
    spCmnCheckClientCtry('MULTIPLEAMCDIST', tMultiAMCDIST, ipModuleId);
    --Balki - HSBC 6.2 - End

    dbg('tUHGenerationLogic ' || tUHGenerationLogic);
    --FCIS 4.6 Changes End     Mahendra    16/July/2001
    IF tUHGenerationLogic = 1 THEN
        IF ipagentcode IS NULL OR ipbranchcode IS NULL THEN
            dbg('Agentcode and Branchcode can not be null');
            RETURN;
        END IF;
    
        SELECT NVL(LastSerialNumber, 0)
          INTO tLastSerialNumber
          FROM ENTITYBASETBL
         WHERE ENTITYID = ipBranchCode
           AND ENTITYTYPE = 'N'
           AND PARENTENTITY = ipAgentCode
           FOR UPDATE;
        dbg('tLastSerialNumber' || tLastSerialNumber);
        --END Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 20-Aug-2004
    
        tLastSerialNumber := tLastSerialNumber + 1;
        dbg(tLastSerialNumber || 'for first logic');
        IF tLastSerialNumber > 99999 THEN
            OpErrorCode   := 'E-SNOEXCEED';
            opErrorNumber := 20090;
            OpErrorAddMsg := 'Running Serial Number exceeded the maximum possible';
            dbg('Last Serial Number > 99999');
            RETURN;
        END IF;
    
        IF L_TANK <> 'Y' THEN
            --9NT1440 - FCIS 9.2 to maint
            UPDATE EntityBaseTbl
               SET LastSerialNumber = tLastSerialNumber
             WHERE ParentEntity = UPPER(ipAgentCode)
                  -- Chitra FCIS 5.1 ITR1 SCF#14 START added upper
               AND EntityID = UPPER(ipBranchCode)
                  -- Chitra FCIS 5.1 ITR1 SCF#14 START End
               AND EntityType = 'N'
               AND Once_Auth = 'Y'
               AND Record_Stat = 'O';
            --9NT1440 - FCIS 9.2 to maint
        ELSE
            DBG('UPDATE DIDNT HAPPEN2');
            IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(IPBRANCHCODE), UPPER(IPAGENTCODE), 'N') THEN
                dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
            END IF;
        END IF;
        --9NT1440 - FCIS 9.2 to maint
        -- FCIS BM changes
    
        agentcode := LPAD(ipAgentcode, 3, '0');
        dbg('Agent Code is' || agentcode);
    
        --branchcode := lpad(to_char(ipbranchcode),3,'0');
        branchcode := LPAD(ipbranchcode, 3, '0');
        dbg(' Branch Code is' || Branchcode);
    
        tUnitHolderNumber := CONCAT(agentcode, CONCAT(branchcode, LPAD(LTRIM(TO_CHAR(tLastSerialNumber)), 5, '0')));
        dbg(' Unit Holder Number is' || tUnitHolderNumber);
    
        dbg('Step 1');
        x := TO_NUMBER(SUBSTR(tUnitHolderNumber, 1, 1)) * 1;
        x := x + TO_NUMBER(SUBSTR(tUnitHolderNumber, 2, 1)) * 2;
        x := x + TO_NUMBER(SUBSTR(tUnitHolderNumber, 3, 1)) * 3;
        x := x + TO_NUMBER(SUBSTR(tUnitHolderNumber, 4, 1)) * 4;
        x := x + TO_NUMBER(SUBSTR(tUnitHolderNumber, 5, 1)) * 5;
        x := x + TO_NUMBER(SUBSTR(tUnitHolderNumber, 6, 1)) * 6;
        x := x + TO_NUMBER(SUBSTR(tUnitHolderNumber, 7, 1)) * 7;
        x := x + TO_NUMBER(SUBSTR(tUnitHolderNumber, 8, 1)) * 8;
        x := x + TO_NUMBER(SUBSTR(tUnitHolderNumber, 9, 1)) * 9;
        x := x + TO_NUMBER(SUBSTR(tUnitHolderNumber, 10, 1)) * 1;
        x := x + TO_NUMBER(SUBSTR(tUnitHolderNumber, 11, 1)) * 2;
        x := x MOD 11;
        x := 11 - x;
    
        IF x < 10 THEN
            chkdigit := TO_CHAR(x);
        ELSIF x = 11 THEN
            chkdigit := '1';
        ELSIF x = 10 THEN
            chkdigit := '0';
        END IF;
    
        tUnitHolderNumber := CONCAT(tUnitHolderNumber, chkdigit);
        dbg(' Unit Holder Number is' || tUnitHolderNumber);
    
    ELSIF tUHGenerationLogic = 2 THEN
        --FCIS 4.6 Changes    Start   Mahendra    16/July/2001
        --Reason: Addition of Distributor Entity
        IF tDistributorInstallation = 0 THEN
            SELECT NVL(LastSerialNumber, 0)
              INTO tLastSerialNumber
              FROM EntityTbl
            -- Chitra FCIS 5.1 ITR1 SCF#14 START added upper
             WHERE EntityType = 'M'
               AND UPPER(EntityID) = UPPER(ipAMCID)
               FOR UPDATE;
            -- Chitra FCIS 5.1 ITR1 SCF#14 START end
        ELSE
            --Balki/Binoy - HSBC 6.2 - Start
            IF tMultiAMCDIST <> 0 THEN
                --Balki/Binoy - HSBC 6.2 - End
                SELECT NVL(LastSerialNumber,0)
                  INTO tLastSerialNumber
                  FROM EntityBaseTbl --9NT1588_FCIS 12.0.4_SUPP_C#20314812_B#18386723  
                -- Chitra FCIS 5.1 ITR1 SCF#14 START added upper
                 WHERE EntityType = 'D'  --PRAVEEN $HSBCHK_R10.3 
                   AND UPPER(EntityID) = UPPER(ipAMCID)
                   FOR UPDATE; --9NT1588_FCIS 12.0.4_SUPP_C#20314812_B#18386723
                --Balki/Binoy - HSBC 6.2 - Start
            ELSE
                SELECT LastSerialNumber
                  INTO tLastSerialNumber
                  FROM EntityTbl
                 WHERE EntityType = 'A'   --PRAVEEN $HSBCHK_R10.3 STARTS
                   AND UPPER(EntityID) = UPPER(ipAMCID)
                   FOR UPDATE; --9NT1588_FCIS 12.0.4_SUPP_C#20314812_B#18386723
            END IF;
            --Balki/Binoy - HSBC 6.2 - End
            -- Chitra FCIS 5.1 ITR1 SCF#14 START End
        END IF;
        --FCIS 4.6 Changes     End        Mahendra    16/July/2001
        tLastSerialNumber := tLastSerialNumber + 1;
        dbg(tLastSerialNumber || 'for second logic');
        IF tLastSerialNumber > 99999999 THEN
            OpErrorCode   := 'E-SNOEXCEED';
            operrornumber := 20090;
            OpErrorAddMsg := 'Running Serial Number exceeded the maximum possible';
            dbg('Last Serial Number > 99999999');
            RETURN;
        END IF;
        --FCIS 4.6 Changes  Start     Mahendra    16/July/2001
        --Reason: Addition of Distributor Entity
        IF tDistributorInstallation = 0 THEN
        
            IF L_TANK <> 'Y' THEN
                --9NT1440 - FCIS 9.2 to maint
                UPDATE EntityBaseTbl
                   SET LastSerialNumber = tLastSerialNumber
                 WHERE EntityID = UPPER(ipAMCID)
                   AND EntityType = 'M'
                   AND Once_Auth = 'Y'
                   AND Record_Stat = 'O';
                --END Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 20-Aug-2004
                --9NT1440 - FCIS 9.2 to maint
            ELSE
                DBG('UPDATE DIDNT HAPPEN3');
                IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(ipAMCID), NULL, 'M') THEN
                    dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
                END IF;
            END IF;
        ELSE
        
            --Balki/Binoy - HSBC 6.2 - Start
            IF tMultiAMCDIST <> 0 THEN
                --Balki/Binoy - HSBC 6.2 - End
                IF L_TANK <> 'Y' THEN
                    --9NT1440 - FCIS 9.2 to maint
                    UPDATE EntityBaseTbl
                       SET LastSerialNumber = tLastSerialNumber
                     WHERE EntityID = UPPER(ipAMCID)
                       AND EntityType = 'D'
                       AND Once_Auth = 'Y'
                       AND Record_Stat = 'O';
                    --9NT1440 - FCIS 9.2 to maint
                ELSE
                    DBG('UPDATE DIDNT HAPPEN4');
                    IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(ipAMCID), NULL, 'D') THEN
                        dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
                    END IF;
                END IF;
            ELSE
                IF L_TANK <> 'Y' THEN
                    --9NT1440 - FCIS 9.2 to maint
                    UPDATE EntityBaseTbl
                       SET LastSerialNumber = tLastSerialNumber
                     WHERE EntityID = UPPER(ipAMCID)
                       AND EntityType = 'A'
                       AND Once_Auth = 'Y'
                       AND Record_Stat = 'O';
                    --9NT1440 - FCIS 9.2 to maint
                ELSE
                    DBG('UPDATE DIDNT HAPPEN5');
                    IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(ipAMCID), NULL, 'A') THEN
                        dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
                    END IF;
                END IF;
                --9NT1440 - FCIS 9.2 to maint
            END IF;
            --Balki/Binoy - HSBC 6.2 - End
        
        END IF;
        BEGIN
            SELECT 1 INTO tUOBD FROM FCISInstalledEntityTbl WHERE INSTALLEDENTITYID = 'UOBD';
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                tUOBD := 0;
        END;
    
        --Harini @HSBC-GTAP FCIS 6.5 Multiple Distribuor Segments End 
        --AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/417 - 30-Aug-2004 - Start)
        IF pkgClientCtryStructures.pkAFSSpecific = 0 OR tDistributorInstallation = 0 THEN
            --AFS Retro Hari@Blore 28/11/2005(Prathish@AFS-UAT5.5/417 - 30-Aug-2004 - End)
            amcid := SUBSTR(RPAD(ipAMCID, 4, '0'), 1, 4);
        ELSE
            --Harini @HSBC-GTAP FCIS 6.5 Multiple Distribuor Segments Start
            dbg('BEFORE tUOBD=' || tUOBD);
            IF tUOBD = 0 AND pkgClientCtryStructures.pkAFSSpecific <> 0 AND tDistributorInstallation <> 0 THEN
                amcid := RPAD(SUBSTR(ipAMCID, 1, 4), 4, '0');
                dbg('BEFORE amcid=' || amcid);
            ELSE
                --Harini End
                amcid := RPAD(SUBSTR(ipModuleID, 4, 4), 4, '0'); --This will be return URTL for AGYURTL agency branch
                dbg('BEFORE ipModuleID amcid=' || amcid);
            END IF;
        
        END IF;
        --tUnitHolderNumber :=  concat(lpad(ltrim(to_char(tLastSerialNumber)),8,'0'), amcid);
        tUnitHolderNumber := amcid || LPAD(LTRIM(TO_CHAR(tLastSerialNumber)), 7, '0');
        --Brian Intime UAT/041 18/Apr/2002 end
        dbg(tUnitHolderNumber);
    
    ELSIF tUHGenerationLogic = 3 THEN
    
        IF ipagentcode IS NULL THEN
            dbg('Agentcode can not be null');
            RETURN;
        END IF;

    
        SELECT LastSerialNumber
          INTO tLastSerialNumber
          FROM ENTITYBASETBL
         WHERE ENTITYID = ipAgentCode
           AND ENTITYTYPE = 'A'
           AND AUTH_STAT = 'A'
           FOR UPDATE;
    
        tLastSerialNumber := tLastSerialNumber + 1;
        dbg(tLastSerialNumber || 'for third logic');
        IF tLastSerialNumber > 9999999 THEN
            OpErrorCode   := 'E-SNOEXCEED';
            opErrorNumber := 20090;
            OpErrorAddMsg := 'Running Serial Number exceeded the maximum possible';
            dbg('Last Serial Number > 9999999');
            RETURN;
        END IF;
    
        --M.Chaudhuri FCIS 5.1 Lot 2 Enhancements Start
        IF L_TANK <> 'Y' THEN
            --9NT1440 - FCIS 9.2 to maint
            UPDATE EntityBaseTbl
               SET LastSerialNumber = tLastSerialNumber
            --AG/Internal#4 4/12/2004 start
            --WHERE ParentEntity = ipAgentCode
            --AND EntityID = 999
            --AND EntityType = 'N'
             WHERE ENTITYID = ipAgentCode
               AND ENTITYTYPE = 'A'
                  --AG/Internal#4 4/12/2004 start
               AND Once_Auth = 'Y'
               AND Record_Stat = 'O';
            --9NT1440 - FCIS 9.2 to maint
        ELSE
            DBG('UPDATE DIDNT HAPPEN6');
            IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(ipAgentCode), NULL, 'A') THEN
                dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
            END IF;
        END IF;
        --9NT1440 - FCIS 9.2 to maint
    
        --UPDATE AgencyBranchTbl
        --SET LastSerialNumber = tLastSerialNumber
        --WHERE AgentCode = ipagentcode and branchcode = 999;
        --M.Chaudhuri FCIS 5.1 Lot 2 Enhancements End
    
        amcid             := SUBSTR(LPAD(ipAMCID, 3, '0'), 2, 2);
        agentcode         := LPAD(ipAgentcode, 3, '0');
        tUnitHolderNumber := CONCAT(LPAD(LTRIM(TO_CHAR(tLastSerialNumber)), 7, '0'), agentcode);
    
        /* ABSA Retro 06-Apr-2001 - Chitra FCIS 4.4.4 ABSA Rel Changes START */
    ELSIF tUHGenerationLogic = 4 THEN
        --Leading six Zeros and a running Serial Number
        tLeadingZeros := '000000';
        --9NT1588_FCIS 12.0.4_SUPP_C#20290677_B#19814073   - Begin
        BEGIN
            SELECT substr(TRIM(PARAMTEXT), 1, 6)
              INTO TLEADINGZEROS
              FROM PARAMSTBL
             WHERE PARAMCODE = 'UHGENSEQ'
               AND paramlanguage = pkgglobal.LANGUAGE;
            dbg('TLEADINGZEROS#' || TLEADINGZEROS);
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                TLEADINGZEROS := '000000';
        END;
        IF NVL(L_TANK, 'N') = 'Y' THEN
            --9NT1588_FCIS 12.0.4_SUPP_C#20324210_B#19661677  
            SELECT NVL(LastSerialNumber, 0)
              INTO tLastSerialNumber
              FROM EntityTbl
             WHERE (EntityID, EntityType) = (SELECT INSTALLEDENTITYID, INSTALLEDENTITYTYPE FROM fcisinstalledentitytbl)
               FOR UPDATE;
            --9NT1588_FCIS 12.0.4_SUPP_C#20324210_B#19661677 Start
        ELSE
            SELECT NVL(LastSerialNumber, 0)
              INTO tLastSerialNumber
              FROM EntityTbl
             WHERE (EntityID, EntityType) = (SELECT INSTALLEDENTITYID, INSTALLEDENTITYTYPE FROM fcisinstalledentitytbl)
               FOR UPDATE OF LastSerialNumber;
        END IF;
        dbg('BEFORE INCREMENT tLastSerialNumber' || tLastSerialNumber);
        tLastSerialNumber := tLastSerialNumber + 1;
        dbg('AFTER INCREMENT tLastSerialNumber' || tLastSerialNumber);
    
        IF tLastSerialNumber > 999999 THEN
            OpErrorCode   := 'E-SNOEXCEED';
            opErrorNumber := 20090;
            OpErrorAddMsg := 'Running Serial Number exceeded the maximum possible';
            dbg('Last Serial Number > 999999');
            RETURN;
        END IF;
        dbg('tLastSerialNumber' || tLastSerialNumber);
    
        --IF L_TANK <> 'Y' THEN  --9NT1440 - FCIS 9.2 to maint
        IF NVL(L_TANK, 'N') <> 'Y' THEN
            --9NT1588_FCIS 12.0.4_SUPP_C#20324210_B#19661677 ends
            UPDATE EntityBaseTbl
               SET LastSerialNumber = tLastSerialNumber
             WHERE (EntityID, EntityType) = (SELECT INSTALLEDENTITYID, INSTALLEDENTITYTYPE FROM fcisinstalledentitytbl)
               AND Once_Auth = 'Y'
               AND Record_Stat = 'O';
            --9NT1440 - FCIS 9.2 to maint
        
        ELSE
            DBG('UPDATE DIDNT HAPPEN7');
            BEGIN
                SELECT INSTALLEDENTITYID, INSTALLEDENTITYTYPE INTO LINSTALLEDENTITYID, LINSTALLEDENTITYTYPE FROM FCISINSTALLEDENTITYTBL;
            EXCEPTION
                WHEN no_data_found THEN
                    DBG('Maintain data in FCISINSTALLEDENTITYTBL');
            END;
            IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(LINSTALLEDENTITYID), NULL, LINSTALLEDENTITYTYPE) THEN
                dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
            END IF;
        END IF;
        --9NT1440 - FCIS 9.2 to maint
    
        --End   Anil For FCIS 5.10 ITR1 SCF#8 on 11-Jan-2004 <<
        --END Prasanna FCIS5.7 9NT224 ABSA Benchmarking Changes 20-Aug-2004
        --Balki/Binoy - HSBC 6.2 - End
    
        --UPDATE AgencyBranchTbl
        --SET LastSerialNumber = tLastSerialNumber
        --WHERE AgentCode = ipagentcode and branchcode = ipBranchcode;
        --M.Chaudhuri FCIS 5.1 Lot2 Enhancements..End
        dbg('After Update');
    
        --AG/PWT-UT/008 Harikrishnan 31/12/2004 start
        dbg('ipUHAccountType -> ' || ipUHAccountType);
        IF ipUHAccountType IS NOT NULL THEN
            dbg('Generating CIF Logic');
            pkgGetParamText.GetParamText('UHGENCODE', ipUHAccountType, tUnitHolderNumber);
        
            tUnitHolderNumber := Concat(tUnitHolderNumber, TO_CHAR(tLastSerialNumber));
        ELSE
            tUnitHolderNumber := CONCAT(tLeadingZeros, LPAD(LTRIM(TO_CHAR(tLastSerialNumber)), 6, '0'));
        END IF;
        --AG/PWT-UT/008 Harikrishnan 31/12/2004 End
    
        /* ABSA Retro - 06-Apr-2001 - Chitra FCIS 4.4.4 ABSA Rel Changes END*/
        --Prathish Mashreq Enhancements added Generation Logic 5
    ELSIF tUHGenerationLogic = 5 THEN
        tUnitHolderNumber := '000000000000';
        --start Bhaskar Akkubhotlu Added this for AJF/PWT/001 on 13th July 2004.
    ELSIF tUHGenerationLogic = 6 THEN
        --This will come only in the case of AJFSpecific.
        spGenUHNumber;
        IF opErrorCode <> 'I-SUCCESS' THEN
            RAISE MandatoryDataErr;
        END IF;
        --end Bhaskar Akkubhotlu Added this for AJF/PWT/001 on 13th July 2004.
        --start Gayatri Added for UH Generation logic 7, format of UH Number is  AA AAAA A NNNNN
        --On 5th Apr 2006
    ELSIF tUHGenerationLogic = 7 THEN
        -- Dinesh HSBC CR-2541 Changes Start
        IF tNewUHid <> 0 THEN
            BEGIN
                SELECT 1
                  INTO tCount
                  FROM paramstbl
                 WHERE paramcode = 'AMCIDFORUHIDGENERATION'
                   AND paramvalue = ipAMCID
                   AND paramlanguage = (SELECT languagecode FROM langsupporttbl WHERE defaultlang <> 0);
            EXCEPTION
				WHEN NO_DATA_FOUND THEN
					DBg('Inside no data found..');
                    tCount := 0;
                WHEN OTHERS THEN
                    tCount := 0;
            END;
        END IF;
        IF tCount > 0 THEN
            tInstalledEntityId   := ipAMCID;
            tInstalledEntityType := 'M';
        ELSE
            -- Dinesh HSBC CR-2541 Changes End
        
            --Business Type and code of Fund Manager/Distributor
        
            SELECT InstalledEntityType, InstalledEntityId INTO tInstalledEntityType, tInstalledEntityId FROM FCISInstalledEntityTbl;
        
            dbg('InstalledEntityType  --> ' || tInstalledEntityType);
            dbg('InstalledEntityId  --> ' || tInstalledEntityId);
            -- Dinesh HSBC CR-2541 Changes Start
        END IF;
        -- Dinesh HSBC CR-2541 Changes End
    
        SELECT NVL(LastSerialNumber, 0), NVL(SequenceType, '0')
          INTO tLastSerialNumber, tSequenceType
          FROM EntityBaseTbl
         WHERE EntityID = tInstalledEntityId
              --Vipul@Hsbc  PROD/4900  on 13-Aug-2014 Start Generated duplicate UHID in PROD Fixed by adding row level lock      
              --AND    EntityType = tInstalledEntityType;
           AND EntityType = tInstalledEntityType
           FOR UPDATE;
        --Vipul@Hsbc  PROD/4900  on 13-Aug-2014 End
    
        dbg(' LastSerialNumber --> ' || tLastSerialNumber);
        dbg(' SequenceType --> ' || tSequenceType);
    
        --for first time.
        IF tSequenceType = '0' THEN
            tSequenceType := 'A';
            --Update SequneceType
            IF L_TANK <> 'Y' THEN
                --9NT1440 - FCIS 9.2 to maint
                UPDATE EntityBaseTbl
                   SET SequenceType = tSequenceType
                 WHERE EntityID = tInstalledEntityId
                   AND EntityType = tInstalledEntityType
                   AND Once_Auth = 'Y'
                   AND Record_Stat = 'O';
                --9NT1440 - FCIS 9.2 to maint
            ELSE
                IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(tInstalledEntityId), NULL, tInstalledEntityType) THEN
                    dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
                END IF;
            END IF;
            --9NT1440 - FCIS 9.2 to maint
        END IF;
    
        tSeqAsciiValue := ASCII(UPPER(tSequenceType));
        dbg('Ascii value of Sequence --> ' || tSeqAsciiValue);
        IF tLastSerialNumber = 9999999 AND tSeqAsciiValue != 90 THEN
            tSeqAsciiValue    := tSeqAsciiValue + 1;
            tLastSerialNumber := 0;
        
            --Update SequneceType
            IF L_TANK <> 'Y' THEN
                --9NT1440 - FCIS 9.2 to maint
                UPDATE EntityBaseTbl
                   SET SequenceType = CHR(tSeqAsciiValue)
                 WHERE EntityID = tInstalledEntityId
                   AND EntityType = tInstalledEntityType
                   AND Once_Auth = 'Y'
                   AND Record_Stat = 'O';
                --9NT1440 - FCIS 9.2 to maint
            ELSE
                DBG('UPDATE DIDNT HAPPEN9');
                IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(tInstalledEntityId), NULL, tInstalledEntityType) THEN
                    dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
                END IF;
            END IF;
            --9NT1440 - FCIS 9.2 to maint
        
        END IF;
    
        dbg('Before incrementing LastSerialNumber ' || tLastSerialNumber);
    
        tLastSerialNumber := tLastSerialNumber + 1;
    
        dbg('After incrementing LastSerialNumber  ' || tLastSerialNumber);
        IF tLastSerialNumber > 9999999 AND tSeqAsciiValue >= 90 THEN
            OpErrorCode   := 'E-SNOEXCEED';
            opErrorNumber := 20090;
            OpErrorAddMsg := 'Running Serial Number exceeded the maximum possible';
            dbg('Last Serial Number > 99999');
            RETURN;
        END IF;
    
        --Update LastSerialNumber
        IF L_TANK <> 'Y' THEN
            --9NT1440 - FCIS 9.2 to maint
            UPDATE EntityBaseTbl
               SET LastSerialNumber = tLastSerialNumber
             WHERE EntityID = tInstalledEntityId
               AND EntityType = tInstalledEntityType
               AND Once_Auth = 'Y'
               AND Record_Stat = 'O';
            --9NT1440 - FCIS 9.2 to maint
        ELSE
            dbg('UPDATE DIDNT HAPPEN1');
            IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(tInstalledEntityId), NULL, tInstalledEntityType) THEN
                dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
            END IF;
        END IF;
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA-5582:: Sahana :: 30-Jul-2021:Starts
		BEGIN
			SELECT 1,paramtext
			INTO tPrefixCount,tprefixvalue
			FROM paramstbl
			WHERE paramcode = 'AMCUHPREFIXIDGENERATION'
			AND paramvalue = ipAMCID
			AND paramlanguage = (SELECT languagecode FROM langsupporttbl WHERE defaultlang <> 0);
		EXCEPTION
		WHEN NO_DATA_FOUND THEN
			DBg('Inside no data found..');
			tPrefixCount := 0;
			tprefixvalue := NULL;
		WHEN OTHERS THEN
			tPrefixCount := 0;
			tprefixvalue := NULL;
		END;
		Dbg('tprefixvalue::'||tprefixvalue);
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA-5582:: Sahana :: 30-Jul-2021:Ends
		--Tarun@HSBC UAT/511 Changes 27-Dec-2018 Start
		--Business will keep FMTWINV UHID to start with TWNR even after segment code change
		IF NVL(ipAMCID,'XYZ123TWNR') = 'FMTWINV' AND NVL(tInstalledEntityId,'XYZ123TWNR') ='TWTR' THEN
		tUnitHolderNumber := LPAD(substr('TWNR', 1, 4), 4, 0) || CHR(tSeqAsciiValue) || LPAD(tLastSerialNumber, 7, 0);
		--Tarun@HSBC UAT/511 Changes 27-Dec-2018 End
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA-5582:: Sahana :: 30-Jul-2021:Starts
		ELSIF tPrefixCount > 0 THEN		
			Dbg('Entering UH prefix generation part');
			tUnitHolderNumber := TRIM(tprefixvalue) || CHR(tSeqAsciiValue) || LPAD(tLastSerialNumber, 7, 0);
		--FCIS_12.4.0.0.0$HSBC_MINT :: Sprint3.2 :: GLOBALTA-5582:: Sahana :: 30-Jul-2021:Ends
		ELSE
        tUnitHolderNumber := LPAD(substr(tInstalledEntityId, 1, 4), 4, 0) || CHR(tSeqAsciiValue) || LPAD(tLastSerialNumber, 7, 0);
		--Tarun@HSBC UAT/511 Changes 27-Dec-2018 Start
		END IF;
		--Tarun@HSBC UAT/511 Changes 27-Dec-2018 End
        dbg('UnitHolderNumber --> ' || tUnitHolderNumber);
    ELSIF tUHGenerationLogic = 8 THEN
        dbg('tUHGenerationLogic --> ' || tUHGenerationLogic);
        SELECT InstalledEntityType, InstalledEntityId INTO tInstalledEntityType, tInstalledEntityId FROM FCISInstalledEntityTbl;
    
        dbg('InstalledEntityType  --> ' || tInstalledEntityType);
        dbg('InstalledEntityId  --> ' || tInstalledEntityId);
    
        SELECT NVL(LastSerialNumber, 0), NVL(SequenceType, '0')
          INTO tLastSerialNumber, tSequenceType
          FROM EntityBaseTbl
         WHERE EntityID = tInstalledEntityId
           AND EntityType = tInstalledEntityType;
    
        dbg(' LastSerialNumber --> ' || tLastSerialNumber);
        dbg(' SequenceType --> ' || tSequenceType);
    
        --for first time.
        IF tSequenceType = '0' THEN
            tSequenceType := 'A';
            --Update SequneceType
            IF L_TANK <> 'Y' THEN
                UPDATE EntityBaseTbl
                   SET SequenceType = tSequenceType
                 WHERE EntityID = tInstalledEntityId
                   AND EntityType = tInstalledEntityType
                   AND Once_Auth = 'Y'
                   AND Record_Stat = 'O';
            ELSE
                DBG('UPDATE DIDNT HAPPEN8');
                IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(tInstalledEntityId), NULL, tInstalledEntityType) THEN
                    dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
                END IF;
            END IF;
        END IF;
    
        tSeqAsciiValue := ASCII(UPPER(tSequenceType));
        dbg('Ascii value of Sequence --> ' || tSeqAsciiValue);
        IF tLastSerialNumber = 9999999 AND tSeqAsciiValue != 90 THEN
            tSeqAsciiValue    := tSeqAsciiValue + 1;
            tLastSerialNumber := 0;
        
            --Update SequneceType
            IF L_TANK <> 'Y' THEN
                UPDATE EntityBaseTbl
                   SET SequenceType = CHR(tSeqAsciiValue)
                 WHERE EntityID = tInstalledEntityId
                   AND EntityType = tInstalledEntityType
                   AND Once_Auth = 'Y'
                   AND Record_Stat = 'O';
            ELSE
                DBG('UPDATE DIDNT HAPPEN9');
                IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(tInstalledEntityId), NULL, tInstalledEntityType) THEN
                    dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
                END IF;
            END IF;
        
        END IF;
    
        dbg('Before incrementing LastSerialNumber ' || tLastSerialNumber);
    
        tLastSerialNumber := tLastSerialNumber + 1;
    
        dbg('After incrementing LastSerialNumber  ' || tLastSerialNumber);
        IF tLastSerialNumber > 9999999 AND tSeqAsciiValue >= 90 THEN
            OpErrorCode   := 'E-SNOEXCEED';
            opErrorNumber := 20090;
            OpErrorAddMsg := 'Running Serial Number exceeded the maximum possible';
            dbg('Last Serial Number > 9999999');
            RETURN;
        END IF;
    
        --Update LastSerialNumber
        IF L_TANK <> 'Y' THEN
            UPDATE EntityBaseTbl
               SET LastSerialNumber = tLastSerialNumber
             WHERE EntityID = tInstalledEntityId
               AND EntityType = tInstalledEntityType
               AND Once_Auth = 'Y'
               AND Record_Stat = 'O';
        ELSE
            dbg('UPDATE DIDNT HAPPEN1');
            IF NOT ENTITYBASETBL_UPD(TLASTSERIALNUMBER, UPPER(tInstalledEntityId), NULL, tInstalledEntityType) THEN
                dbg('FAILED IN THE UPDATE OF ENTITYBASETBL_UPD');
            END IF;
        END IF;
    
        -- Format of Unitholder id AAAA A NNNNNNN
        tUnitHolderNumber := SUBSTR(tInstalledEntityId, 0, 4) || CHR(tSeqAsciiValue) || LPAD(tLastSerialNumber, 7, 0);
        dbg('UnitHolderNumber --> ' || tUnitHolderNumber);

	
  -------FCIS_12.4.0.0.0$HSBCHK_R5 :: manisha jha :: BS_LOGIC Variables added::Starts
	ELSIF tuhgenerationlogic ='-1' THEN --BS_LOGIC
    pkgCustomUtils_Custom.spGenerateBScheckdigit_custom(NULL,
                                                        ipAMCID,
                                                        ipInvestorPref,
                                                        tBSCheckDigit,
                                                        tUHNumber,
                                                        tpErrorCode,
                                                        tErrorAddMsg
                                                            );
     IF tpErrorCode <>'I-SUCCESS' THEN
        dbg('Value error');
        opErrorCode        := tpErrorCode;
        opErrorAddMsg      := tErrorAddMsg;
        opUnitHolderNumber := '';
        Dbg('Investor Performance:-'||ipInvestorPref);
        RETURN;
     ELSE                                                       
    tUnitHolderNumber:=tUHNumber||tBSCheckDigit;
      Dbg('UnitHolderNumber --> '|| tunitholdernumber);                                                        
     END IF;
   /* begin
		select paramtext into tparamtxt
		from paramstbl
		where paramcode='BSUHGENLOGIC'
		and paramvalue=ipAMCID;
		exception
		  when NO_DATA_FOUND then
			  dbg('No records');
			  opErrorCode        := 'E-NOTFOUND';
			  opErrorNumber      := 20037;
			  opErrorAddMsg      := 'No Data Found in paramstbl for paramcode and paramvalue';
		end;
		spStringDelimiter
						(
						tparamtxt
						,'|'
						,tTblRow
						,tCount
						);
    dbms_output.put_line(tTblRow.Count);
		For i In 1 .. tTblRow.Count Loop
      dbms_output.put_line(tTblRow(i));   
		End Loop;
    IF tTblRow(1)='HKG' THEN--BS_HKG_LOGIG
      tClientctry:='HKG';
      L_CHKDIGIT:=4;
      WHILE L_CHKDIGIT=4
      LOOP
        pkgCustomUtils_Custom.spGenerateBScheckdigit_custom(NULL,
                                                            tTblRow(2),
                                                            tTblRow(3),
                                                            tTblRow(4),
                                                            tClientctry,
                                                            tBSCheckDigit,
                                                            tUHNumber
                                                            );
        L_CHKDIGIT:=to_number(tBSCheckDigit);
      END LOOP;
      tUnitHolderNumber:=tUHNumber||tBSCheckDigit;
      Dbg('UnitHolderNumber --> '|| tunitholdernumber);
    ELSIF tTblRow(1)='TWN' THEN--BS_TWN_LOGIG
      tClientctry:='TWN';
      IF ipInvestorPref IS NULL THEN
        dbg('Value error');
        opErrorCode        := 'E-MANDATORY';
        opErrorAddMsg      := 'Investment Preference for Unitholder';
        opUnitHolderNumber := '';
        Dbg('Investor Performance:-'||ipInvestorPref);
        RETURN;
      END IF;
		  IF ipInvestorPref='ON' or L_InvestorPref = 'ON'	THEN
        tPrefix:=tTblRow(2);
      ELSIF ipInvestorPref='OFF' THEN
        tPrefix:=tTblRow(3);
      END IF;
      pkgCustomUtils_Custom.spGenerateBScheckdigit_custom(NULL,
                                                          tPrefix,
                                                          tTblRow(4),
                                                          tTblRow(5),
                                                          tClientctry,
                                                          tBSCheckDigit,
                                                          tUHNumber
                                                            );
      tUnitHolderNumber:=tUHNumber||tBSCheckDigit;
      Dbg('UnitHolderNumber --> '|| tunitholdernumber);
    ELSE
      dbg('no validation');
   END IF;*/ 
    ------FCIS_12.4.0.0.0$HSBCHK_R4 :: Tanmay ::  UnitHolderLogic for Taiwan and HKG :: Starts
		/*L_CHKDIGIT:=4;
		WHILE L_CHKDIGIT=4
		LOOP
			pkgCustomUtils_Custom.spGenerateBScheckdigit_custom(NULL,
																tBSCheckDigit,
																tUHNumber
																);
			L_CHKDIGIT:=to_number(tBSCheckDigit);
		END LOOP;
		tUnitHolderNumber:=tUHNumber||tBSCheckDigit;
		Dbg('UnitHolderNumber --> '|| tunitholdernumber);
		
	ELSIF tUHGenerationLogic=-2 THEN--BS_TWN_LOGIC 
		Dbg('NOT YET DONE'); 
		IF ipInvestorPref IS NULL 	THEN--TEMPORARY TILL THE LOGIC IS FULLY FINALIZED
			--L_InvestorPref :='ON';
			dbg('Value error');
			opErrorCode        := 'E-MANDATORY';
			opErrorAddMsg      := 'Investment Preference for Unitholder';
			opUnitHolderNumber := '';
			Dbg('Investor Performance:-'||ipInvestorPref);
			RETURN;			
		END IF;
		IF ipInvestorPref='ON' or L_InvestorPref = 'ON'	THEN 
			L_ACCOUNT_NO:='980'; 
		
		ELSIF ipInvestorPref='OFF' THEN 
			L_ACCOUNT_NO:='981'; 
		END IF; 
		tUnitHolderNumber:=L_ACCOUNT_NO||LPAD(TO_CHAR(BS_TWN_LOGIC.nextval),7,0)||'CL'; 
		Dbg('UnitHolderNumber --> ' || tUnitHolderNumber);
	------FCIS_12.4.0.0.0$HSBCHK_R4 :: Tanmay ::  UnitHolderLogic for Taiwan and HKG :: ENDS
*/
	END IF;

    /* ABSA Retro - 06-Apr-2001 - Chitra FCIS 4.4.4 ABSA Rel Changes*/
    --start Bhaskar Akkubhotlu Modified thsi for AJF/PWT/001 on 13th July 2004.
    --IF tUHGenerationLogic  NOT IN (1,4,5) THEN
    -- FCIS6.3 HSBC, Added UH Gen logic 7 in the below IF condition on 06/Apr/2006 by Girish.
    --IF tUHGenerationLogic  NOT IN (1,4,5,6) THEN
    IF tUHGenerationLogic NOT IN (1, 4, 5, 6, 7, 8,-1,-2) THEN
        --IF tUHGenerationLogic  != 1 THEN
        --Brian Intime UAT/041 18/Apr/2002 start
        /*
        x := to_number(substr(tUnitHolderNumber,1,1));
        x1 :=(x + to_number(substr(tUnitHolderNumber,2,1))) * 2;
        x := to_number(substr(tUnitHolderNumber,3,1));
        x2 :=(x + to_number(substr(tUnitHolderNumber,4,1))) * 3;
        x := to_number(substr(tUnitHolderNumber,5,1));
        x3 :=(x + to_number(substr(tUnitHolderNumber,6,1))) * 4;
        x := to_number(substr(tUnitHolderNumber,7,1));
        x4 :=(x + to_number(substr(tUnitHolderNumber,8,1))) * 5;
        x := x1 + x2 + x3 + x4 + to_number(amcid);
        
        If x > 99 THEN
            chkdigit := substr(to_char(x), -2 ,2);
        ELSE
            chkdigit := rtrim(ltrim(to_char(x)));
        END IF;
                */
        SELECT TO_CHAR(SYSDATE, 'SS') INTO chkdigit FROM Dual;
        IF tUHGenerationLogic = 2 THEN
            IF pkgClientCtryStructures.pkHSBCSpecific = 0 THEN
                --Ashok@HSBC FCIS6.5 UAT/3050
                zChkDigit := RPAD(SUBSTR(chkdigit, 2, 2), 1, '0');
            ELSE
                zChkDigit := SUBSTR(PkgUnitholderStruct.pkgUnitHolderInfo.UHAccountType, 1, 1); -- Investment/UH Account Type for the check digit.
            END IF;
        ELSE
            zChkDigit := LPAD(chkdigit, 2, '0');
        END IF;
        --tUnitHolderNumber := concat(tUnitHolderNumber, zChkDigit);
        tUnitHolderNumber := tUnitHolderNumber || zChkDigit;
        --Brian Intime UAT/041 18/Apr/2002 end
    END IF;

    dbg(' Unit Holder Number is' || tUnitHolderNumber);

    opUnitHolderNumber := tUnitHolderNumber;
    opErrorCode        := 'I-SUCCESS';
    opErrorNumber      := 20056;
    opErrorAddMsg      := '';

EXCEPTION
    --start Bhaskar Akkubhotlu Modified this for AJF/PWT/001 on 15th July 2004.
    WHEN MandatoryDataErr THEN
        opErrorCode   := 'E-MANDETAILS';
        opErrorAddMsg := 'AgentCode, BranchCode, ModuleID are Mandatory.';
        opErrorNumber := 90148;
        --end Bhaskar Akkubhotlu Modified this for AJF/PWT/001 on 15th July 2004.
    WHEN VALUE_ERROR THEN
        dbg('Value error');
        opErrorCode        := 'E-VALUE';
        opErrorNumber      := 20037;
        opErrorAddMsg      := 'UnitHolderGenerationLogic';
        opUnitHolderNumber := '';
    WHEN NO_DATA_FOUND THEN
        dbg('No records');
        opErrorCode        := 'E-NOTFOUND';
        opErrorNumber      := 20037;
        opErrorAddMsg      := 'No Data Found in ENTITYTBL for AMCID';
        opUnitHolderNumber := '';
    WHEN OTHERS THEN
        dbg('Others');
        opErrorCode        := 'E-SELECT';
        opErrorNumber      := 20043;
        opErrorAddMsg      := 'ENTITYTBL' || SUBSTR(SQLERRM, 1, 200);
        opUnitHolderNumber := '';
    
END;
/
