CREATE OR REPLACE PROCEDURE SPMARKUHFORDORMANCY_H_CUSTOM( ipKeyString          SpResultTbl.Keystring%Type
														,ipAppDate              SysParamTbl.DateToday%Type
														,ipModuleid             SysParamTbl.Fpkey%Type
														,ipUserid               UnitHolderTbl.Maker_ID%Type
														)
as
/*------------------------------------------------------------------------------------------
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright ©  1995 - 2016  Oracle and/or its affiliates.  All rights reserved.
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


/***************************************************************************************************
STORED PROCEDURE         : spmarkuhfordormancy_h_Custom
PURPOSE                  : This Procedure is used to gets all the Uniholders whose Transaction
							date + the dormancy period( defined in Paramshdrtbl - DORMANCY PERIOD)
							is greater than the application date.  Updates those Unitholder's stop
							account as 1,stop account code as defined paramsallowedoperationstbl
							for the paramcode RPOCODE and paramvalue DORMANT and stop account
							reason as Dormant.
ARGUMENTS                : keystring , AppDate , Module ID, User ID
RETURN VALUE             : None
STORED PROCEDURES/
FUNCTIONS CALLED         : 
TABLES ACCESSED          : 
ERROR CODES              : 
PARAMETERS               : None
AUTHOR                   : Iftekhar Javeed
DATE CREATED             : 04/07/2016


**  Changed by              : 
**  Change date             : 
**  Purpose of change       : 
****************************************************************************************************/



--Declare local variables
tDormancyCheckDate          date;
exp_no_data_Paramstbl       Exception;
exp_oracle                  Exception;
exp_nodata_paramallowopstbl Exception;
exp_inserthistoryrecs       Exception;
tToBeAFSSpecific            number(1);
tStopAccountCode            paramallowedoperationstbl.operationbits%type;
--Harini Start For HSBC-SGP Migration on 28/10/2008
tUHDORMNTCHKREQ            number(1);
--Harini End For HSBC-SGP Migration on 28/10/2008
--Pavitra :: IFS-ORA388 :: FCIS 6.5.0.11.1HSBCHK :: CRF2562 :: 27-12-2011 :: Start
cDormancyCheckCur   EntityBaseTbl%ROWTYPE;
cUHIDCheckForDormancyCur unitholderinfotbl%ROWTYPE;
cDormancyDateAMC DATE;
tEntityid EntityBaseTbl.ENTITYID%TYPE;
--Pavitra :: IFS-ORA388 :: FCIS 6.5.0.11.1HSBCHK :: CRF2562 :: 27-12-2011 :: End
--Prashant@GSUPP PROD/5099 Start 05-02-2015
tUhNotDormant Number(5);
--Prashant@GSUPP PROD/5099 END 05-02-2015
PKGERRORMESSAGE         SPRESULTTBL.DESCRIPTION%TYPE;
PKGERRORCODE            SPRESULTTBL.ERRORCODE%TYPE;
PKGERRORTABLE           SPRESULTTBL.TABLENAME%TYPE;
--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 15.1 :: 04-Jun-2025 :: Starts
--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Starts
--tStopCode			PARAMSTBL.PARAMVALUE%TYPE;
tStopCode				PARAMSTBL.PARAMTEXT%TYPE;
--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Ends
--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 15.1 :: 04-Jun-2025 :: Ends 

/* Cursor cUnitHolder is used to get all the Unitholders whose account status is in
dormancy period i.e Unitholder's has no transactions for the specified
period from his last transaction
*/
--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Starts
tGtaEnabled		PLS_INTEGER:=0;
--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Ends



cursor cUnitHolder
is
	/*Start Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check
	select  a.*
	from    unitholderinfotbl a
	whre 	StopAccount	= 0
	*/
	SELECT  UnitHolderID
	FROM    UnitHolderTbl_Custom a
	WHERE   NVL (StopAccount,0)	= 0
	/*End Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check*/
and     exists              (   select  1
								from    unitholdertbl b
								where   b.unitholderid      = a.unitholderid
								and     b.AUTH_STAT  = 'A'
								and     b.typeclosed        = 'N'
							 )
--start Bhaskar Akkubhotlu FCIS 5.7 ITR#2 SCF#25 on 24th Aug 2004.
--and       tDormancyCheckDate > (  select  max(lasttransactiondate)
and     tDormancyCheckDate >= ( select  max(lasttransactiondate)
--end Bhaskar Akkubhotlu FCIS 5.7 ITR#2 SCF#25 on 24th Aug 2004.
								from    unitholderfundtbl c
								where   c.unitholderid = a.unitholderid
							  )
--Sandip@HSBC UAT/3717
and Exists  ( Select 1
	From unitholderfundtbl C
	where c.Unitholderid = a.Unitholderid
	Having SUM(UnitBalance+BlockedUnits+ProvisionalUnits)=0);
--Sandip@HSBC UAT/3717


--Pavitra :: IFS-ORA388 :: FCIS 6.5.0.11.1HSBCHK :: CRF2562 :: 27-12-2011 :: Start
cursor cDormancyCheck
Is
select EntityID, DORMANCYPERIODDAYS
from Entitybasetbl_Custom
where DORMANCYPERIODDAYS IS NOT NULL
and entitytype = 'M';

cursor cUHIDCheckForDormancy
Is
	/*Start Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check
	select a.*
	from  unitholderinfotbl a
	whre 	StopAccount	= 0
	*/
	SELECT	UnitHolderID
	FROM	UnitHolderTbl_Custom a
	WHERE   NVL (StopAccount,0)	= 0
	/*End Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check*/
and     exists 	( 	select  1
					from    unitholdertbl b
					where   b.unitholderid = a.unitholderid
					AND b.amcid = tEntityid
					and		b.AUTH_STAT  = 'A'
					and     b.typeclosed        = 'N'
				)
and cDormancyDateAMC >= (Select max(lasttransactiondate)
						from unitholderfundtbl d
						where   d.unitholderid = a.unitholderid
						 )
--Sandip@HSBC UAT/3717
and Exists  ( Select 1
	From unitholderfundtbl C
	where c.Unitholderid = a.Unitholderid
	Having SUM(UnitBalance+BlockedUnits+ProvisionalUnits)=0);
--Sandip@HSBC UAT/3717

--Pavitra :: IFS-ORA388 :: FCIS 6.5.0.11.1HSBCHK :: CRF2562 :: 27-12-2011 :: End
cUnitHolderRec      UnitHolderInfoTbl%ROWTYPE;

/*Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check*/
tHighDateValue		DATE;
tChar				VARCHAR2 (2);
/*End Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check*/
PROCEDURE DBG(P_MSG VARCHAR2)  IS
L_MSG     VARCHAR2(32767);
BEGIN
L_MSG := 'SPMARKUHFORDORMANCY_H_CUSTOM ==> '||P_MSG;
DEBUG.PR_DEBUG('CV' ,L_MSG);
END DBG;

BEGIN

SavePoint MarkUHDormancy;

DBG('Beginning of Unitholder Dormancy Check');
	--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Starts
	Dbg('pkgGlobal.gtaEnabled : '||pkgGlobal.gtaEnabled);
	Dbg('pkgglobal.abrcrossbranching : '||pkgglobal.abrcrossbranching);
	IF pkgglobal.abrcrossbranching = 1 AND pkgGlobal.gtaEnabled <> 0 THEN
		tGtaEnabled := 1;
	END IF;
	Dbg('tGtaEnabled : '||tGtaEnabled);
	--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Ends
--Harini Start For HSBC-SGP Migration on 28/10/2008
--To Remove the dependency of pkgAFSSpecific variable as a part of Migartion Process


/* Client Country Check is made for the function.Applicable only for AFS*/
--spcmncheckclientctry('AFSSPECIFIC',tToBeAFSSpecific,ipModuleid);

/*Client Country Check is made Generalized*/
spcmncheckclientctry('UHDORMNTCHKREQ',tUHDORMNTCHKREQ,ipModuleid);

--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Starts 
DBG('GETTING THE STOPCODE SC_DORMANT FROM PARAMSTBL');
--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Starts
/*BEGIN 
	SELECT 
		PARAMVALUE
	INTO 
		tStopCode
	FROM 
		PARAMSTBL
	--WHERE PARAMCODE = 'STOPCODE_DORMANT'
	WHERE PARAMCODE LIKE ('SC_DORMANT%') 
	AND PARAMLANGUAGE = pkgGlobal.Language
	AND PARAMTEXT = PKGGLOBAL.ModuleId;
EXCEPTION 
	WHEN no_data_found THEN 
		tStopCode:= NULL;
	WHEN OTHERS THEN 
		tStopCode:= NULL;
END;*/
BEGIN 
	SELECT PARAMTEXT INTO  tStopCode
	FROM PARAMSTBL
	WHERE PARAMCODE = 'SC_DORMANT'
	AND PARAMLANGUAGE = PKGGLOBAL.LANGUAGE
	AND PARAMVALUE = PKGGLOBAL.MODULEID;
EXCEPTION 
	WHEN NO_DATA_FOUND THEN 
		tStopCode:= 'DORMANT';
	WHEN OTHERS THEN 
		tStopCode:= NULL;
END;
--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Ends
DBG('tStopCode'||tStopCode);
--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Ends 
 IF  (tUHDORMNTCHKREQ = 1) THEN
--if  (tToBeAFSSpecific = 1) then
--Harini End For HSBC-SGP Migration on 28/10/2008

	DBG('Logged in Moduleid is AFS SPECIFIC Module');

	/* Selecting the dormancy period from the paramshdrtbl.
	Dormancy period is defined in months*/

	DBG('Getting the Dormancy Period from paramstbl');

	begin
			select  add_months(ipappdate, '-'||nvl(a.paramvalue,0))
		into    tDormancyCheckDate
		from    paramstbl   a
		where   a.paramcode = 'DORMANCYPERIOD'
		and     rownum      = 1;
	exception
	when no_data_found then
		spInsertResultTbl('I-SUCCESS','','Activity Completed-DORMANT data not present','SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20056);
		commit;
	return;
	when others then
		raise exp_oracle;
	end;

	DBG('Date at which Unitholder''s Account status is changed to Dormant :'||tDormancyCheckDate);

	/* Below Select Statement is used for getting the
	Operation bits from paramsallowedoperationstbl which
	is nothing but the stop account code for the Unitholder
	whose account status is dormant*/

	DBG('Getting the stop account code from Paramsallowedoperationstbl');

	begin
		select  a.operationbits
		into    tStopAccountCode
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1::Issue33:: Sanjay Ajit :: 18-August-2016 :: Starts
		--from    paramallowedoperationstbl   a
		from    paramallowoperationstbl_custom   a
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1::Issue33:: Sanjay Ajit :: 18-August-2016 :: Ends
		where   a.paramcode     = 'RPOCODE'
		and     a.paramvalue    = 'DORMANT'
		--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Stop Codes Handling: sai kumar :: 26-JUN-2011 :: Start
		--And a.AuthStatus = 'A'
		--FCIS 6.5 IFS-ORA265 :: HSBC_LUX_2A Delta : Stop Codes Handling: sai kumar :: 26-JUN-2011 :: End
		and     rownum          = 1;
	exception
		when no_data_found then
			spInsertResultTbl('I-SUCCESS','','Activity Completed-DORMANT data not present','SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20056);
			commit;
			return;
		when others then
			raise exp_oracle;
	end;
	/*Start Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check*/
	BEGIN
		SELECT	HighDateValue
		INTO	tHighDateValue
		FROM	DefaultsTbl
		WHERE	FPKey	= (
						   SELECT 	'FMG' || InstalledEntityID 
						   FROM 	FCISInstalledEntityTbl
						  )
		AND 	ROWNUM < 1;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			tHighDateValue := ADD_MONTHS (ipAppDate, 10*12);
	END;

	DBG('Stop account Code for the Unitholder''s Whose Account status is Dormant : '||tStopAccountCode);


	/* This For Loop is used to inserting all the history tables
	of the Unitholder and to update the Unitholder fields related
	to stop account code.*/

	DBG('Process of Updating the Stop Account Infor for The Unitholder Starts');

	for cunitholderrec in cunitholder
	loop
	--Prashant@GSUPP PROD/5099 Start 05-02-2015
	 select count(a.unitholderid) into tUhNotDormant
	  from consolidatedtxntbl a
	  where a.unitholderid =cunitholderrec.unitholderid
	  and a.allotedflag ='N'
	  and a.oldtransactionnumber is null;

  If tUhNotDormant=0 then
	--Prashant@GSUPP PROD/5099 END 05-02-2015
			DBG('Process of Inserting all the current records for The Unitholder - '||cunitholderrec.unitholderid||' to its history table Starts');
			/* Inserts all the present records into history tables of the Unitholder */

			pkgunitholderdal.inserthistoryrecs(cunitholderrec.unitholderid,false,pkgerrorcode,pkgerrortable,pkgerrormessage);

			DBG('Process of Inserting all the current records for The Unitholder - '||cunitholderrec.unitholderid||' to its history table Ends');

			If pkgErrorCode = 'I-SUCCESS' Then

					/* This statement update the stop account related
					Info for the Unitholder whose account status is in
					dormancy period and whose stop account is not set
					already */
					/*Start Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check
					-- commenting as not required for HSBC as the same has been handled via UnitHolderTbl_Custom tbl.
					Update  UnitHolderInfoTbl
					set     StopAccount         = 1,
					
							rpocode             = 'DORMANT',
							StopAccountReason   = 'DORMANT',
							StopAccountCode     = tStopAccountCode
							--EffectiveDate         = ipappdate
					where   unitholderid        = cunitholderrec.unitholderid
					--and     authrejectstatus    = 'A'
					and     StopAccount         = 0;
					*/
					UPDATE	UnitHolderTbl_Custom
					SET		StopAccount			= 1
					WHERE	UnitHolderID		= cUnitHolderRec.UnitHolderID
					AND		NVL (StopAccount,0)	= 0;
					-- inserting entries into UHRPOEntityMapTbl_Custom, UHStopCodeRestrictionTbl tables to show details into the screen
					IF SQL%ROWCOUNT > 0 THEN
						--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Starts
						/*
						--FCIS_14.4.0.0.0$HSBCMINT::Sprint2.4 :: GLOBALTA-3548 :: Bidisha :: 10-Jun-2021 :: Starts
						--FOR i IN 1..3
						FOR i IN 1..4
						--FCIS_14.4.0.0.0$HSBCMINT::Sprint2.4 :: GLOBALTA-3548 :: Bidisha :: 10-Jun-2021 :: Ends
						LOOP
							--FCIS_14.4.0.0.0$HSBCMINT::Sprint2.4 :: GLOBALTA-3548 :: Bidisha :: 10-Jun-2021 :: Starts
							/*IF i = 1 THEN
								tChar := 'F'; -- All Funds
							ELSIF i = 2 THEN
								tChar := 'FF'; -- All Fund Families
							ELSE
								tChar := 'G'; -- All Legal Entities
							END IF; */
							/*
							IF i = 1 THEN
								tChar := 'M';
							ELSIF i = 2 THEN
								tChar := 'G';
							ELSIF i = 3 THEN
								tChar := 'FF';
							ELSE 
								tChar := 'F';
							END IF;
							--FCIS_14.4.0.0.0$HSBCMINT::Sprint2.4 :: GLOBALTA-3548 :: Bidisha :: 10-Jun-2021 :: Ends
							*/
							--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Ends
							INSERT INTO UHRPOEntityMapTbl_Custom
							(
							 UnitHolderID,
							 StopCode,
							 EffectiveDate,
							 EntityID,
							 EntityType
							)
							VALUES
							(
							 cUnitHolderRec.UnitHolderID,
							 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Starts
							 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Starts
							 /*(
								CASE 
									--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Starts
									--WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA') THEN tStopCode
									WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA','FMGUKTR','FMGSITR') THEN tStopCode
									--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Ends
									ELSE 'DORMANT'
								END
							 ),
							 --'DORMANT',
							 --tStopCode, */
							 tStopCode,
							 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Ends
							 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Ends 
							 ipAppDate,
							 --FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Starts
							 --'ALL',
							 (CASE 
								WHEN tGtaEnabled=0 THEN (SELECT AmcID from UnitholderTbl where UnitholderId = cUnitHolderRec.UnitHolderID)
								ELSE 'ALL'
								END),							 
							 --FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Ends
							 tChar
							);
						--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Starts
						--END LOOP;
						--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Ends
						INSERT INTO UHStopCodeRestrictionTbl
						(
						 UnitHolderID,
						 StopCode,
						 StopAccountCode,
						 Reason,
						 EffectiveDate,
						 ReleaseDate
						)
						VALUES
						(
						 cUnitHolderRec.UnitHolderID,
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Starts 
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Starts
						/*(
							CASE 
								--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Starts
								--WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA') THEN tStopCode
								WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA','FMGUKTR','FMGSITR') THEN tStopCode
								--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Ends
								ELSE 'DORMANT'
							END
						 ),
						 --'DORMANT',
						 --tStopCode, */
						 tStopCode,
						  --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Ends
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Ends 
						 tStopAccountCode,
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Starts
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Starts
						 /*(
							CASE 
								--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Starts
								--WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA') THEN tStopCode
								WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA','FMGUKTR','FMGSITR') THEN tStopCode
								--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Ends
								ELSE 'DORMANT'
							END
						 ),
						 --'DORMANT',
						 --tStopCode, */
						 tStopCode,
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Ends
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Ends 
						 ipAppDate,
						 tHighDateValue
						);
					END IF;
					/*End Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check*/
					DBG('Stop Account Info has been updated successfully for the Unitholderid : '||cunitholderrec.unitholderid);
			Else
					raise exp_inserthistoryrecs;
			End If;
		--Prakash - End
	--Prashant@GSUPP PROD/5099 Start 05-02-2015
		End If;
	--Prashant@GSUPP PROD/5099 End 05-02-2015
	end loop;

	DBG('Updating Stop Account Information for All Unitholders got Completed');
	spInsertResultTbl('I-SUCCESS','UnitHolderInfoTbl','Successfully Updated','SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20056);

--Sandip@HSBC/UAT/3717
--else
--    DBG('Logged in Moduleid is not an AFS SPECIFIC Module');
--    spInsertResultTbl('I-SUCCESS','','Activity Completed-Client Code of the Logged in Module is not AFS','SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20056);
--end if;
--Sandip@HSBC/UAT/3717

	--commit;
	--Pavitra :: IFS-ORA388 :: FCIS 6.5.0.11.1HSBCHK :: CRF2562 :: 27-12-2011 :: Start
	/*Start Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check
	-- tStopAccountCode is already fetched from above select statement and hence commening
	begin
		select  a.operationbits
		into    tStopAccountCode
		from    paramallowedoperationstbl   a
		where   a.paramcode     = 'RPOCODE'
		and     a.paramvalue    = 'DORMANT'
		--And a.AuthStatus = 'A'
		and     rownum          = 1;
	exception
		when no_data_found then
			 spInsertResultTbl('I-SUCCESS','','Activity Completed-DORMANT data not present','SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20056);
			commit;
			return;
		when others then
			raise exp_oracle;
	end;
	End Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check*/
	for cDormancyCheckCur in cDormancyCheck
	loop
		DBG('cDormancyCheckCur.EntityID'||cDormancyCheckCur.EntityID);
		DBG('cDormancyCheckCur.DORMANCYPERIODDAYS'||cDormancyCheckCur.DORMANCYPERIODDAYS);
		--Sandip@HSBC/UAT/3717
		--select add_months(ipAppDate,-(cDormancyCheckCur.DORMANCYPERIODDAYS)) INTO cDormancyDateAMC
		select (ipAppDate-(cDormancyCheckCur.DORMANCYPERIODDAYS)) INTO cDormancyDateAMC
		from Dual;
		--Sandip@HSBC/UAT/3717
		tEntityid := cDormancyCheckCur.EntityID;
		DBG('entityid..'||tEntityid);
		DBG('cDormancyDateAMC--'||cDormancyDateAMC);
		DBG('Getting the stop account code from Paramsallowedoperationstbl');
		DBG('Stop account Code for the Unitholder''s Whose Account status is Dormant : '||tStopAccountCode);
		DBG('Process of Updating the Stop Account Infor for The Unitholder Starts');
			for cUHIDCheckForDormancyCur in cUHIDCheckForDormancy
			loop
	--Prashant@GSUPP PROD/5099 Start 05-02-2015
	DBG('cUHIDCheckForDormancyCur.unitholderid'||cUHIDCheckForDormancyCur.unitholderid);
	 select count(a.unitholderid) into tUhNotDormant
	  from consolidatedtxntbl a
	  where a.unitholderid =cUHIDCheckForDormancyCur.unitholderid
	  and a.allotedflag ='N'
	  and a.oldtransactionnumber is null;
	DBG('tUhNotDormant '||tUhNotDormant);
	  If tUhNotDormant=0 Then
	--Prashant@GSUPP PROD/5099 End 05-02-2015
				DBG('cUHIDCheckForDormancyCur.unitholderid'||cUHIDCheckForDormancyCur.unitholderid);
				/* Inserts all the present records into history tables of the Unitholder */
				pkgunitholderdal.inserthistoryrecs(cUHIDCheckForDormancyCur.unitholderid,false,pkgerrorcode,pkgerrortable,pkgerrormessage);
				DBG('Process of Inserting all the current records for The Unitholder - '||cUHIDCheckForDormancyCur.unitholderid||' to its history table Ends');
				If pkgErrorCode = 'I-SUCCESS' Then
					/* This statement update the stop account related
					Info for the Unitholder whose account status is in
					dormancy period and whose stop account is not set
					already */
					/*Start Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check
					-- commenting as not required for HSBC as the same has been handled via UnitHolderTbl_Custom tbl.
					Update  UnitHolderInfoTbl
					set     StopAccount         = 1,
							rpocode             = 'DORMANT',
							StopAccountReason   = 'DORMANT',
							StopAccountCode     = tStopAccountCode
					where   unitholderid        = cUHIDCheckForDormancyCur.unitholderid
					--and     authrejectstatus    = 'A'
					and     StopAccount         = 0;
					*/
					UPDATE	UnitHolderTbl_Custom
					SET		StopAccount			= 1
					WHERE	UnitHolderID		= cUHIDCheckForDormancyCur.UnitHolderID
					AND		NVL (StopAccount,0)	= 0;
					-- inserting entires into UHRPOEntityMapTbl_Custom, UHStopCodeRestrictionTbl tables to show details into the screen
					IF SQL%ROWCOUNT > 0 THEN
						--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Starts
						/*
						--FCIS_14.4.0.0.0$HSBCMINT::Sprint2.4 :: GLOBALTA-3548 :: Bidisha :: 10-Jun-2021 :: Starts
						--FOR i IN 1..3
						FOR i IN 1..4
						--FCIS_14.4.0.0.0$HSBCMINT::Sprint2.4 :: GLOBALTA-3548 :: Bidisha :: 10-Jun-2021 :: Ends
						LOOP
							--FCIS_14.4.0.0.0$HSBCMINT::Sprint2.4 :: GLOBALTA-3548 :: Bidisha :: 10-Jun-2021 :: Starts
							/*IF i = 1 THEN
								tChar := 'F'; -- All Funds
							ELSIF i = 2 THEN
								tChar := 'FF'; -- All Fund Families
							ELSE
								tChar := 'G'; -- All Legal Entities
							END IF; */
							/*
							IF i = 1 THEN
								tChar := 'M';
							ELSIF i = 2 THEN
								tChar := 'G';
							ELSIF i = 3 THEN
								tChar := 'FF';
							ELSE 
								tChar := 'F';
							END IF;
							--FCIS_14.4.0.0.0$HSBCMINT::Sprint2.4 :: GLOBALTA-3548 :: Bidisha :: 10-Jun-2021 :: Ends
							*/
							--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Ends
							INSERT INTO UHRPOEntityMapTbl_Custom
							(
							 UnitHolderID,
							 StopCode,
							 EffectiveDate,
							 EntityID,
							 EntityType
							)
							VALUES
							(
							 cUHIDCheckForDormancyCur.UnitHolderID,
							 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Starts
							 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Starts
							 /*(
							 CASE 
								--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Starts
								--WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA') THEN tStopCode
								WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA','FMGUKTR','FMGSITR') THEN tStopCode
								--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Ends
								ELSE 'DORMANT'
							 END
							 ),
							 --'DORMANT',
							 --tStopCode, */
							 tStopCode,
							 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Ends
							 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Ends 
							 ipAppDate,
							 --FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Starts
							 --'ALL',
							 (CASE 
								WHEN tGtaEnabled=0 THEN (SELECT AmcID FROM UnitholderTbl WHERE UnitholderId = cUHIDCheckForDormancyCur.UnitHolderID)
								ELSE 'ALL'
								END),
							--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Ends
							 tChar
							);
						--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Starts
						--END LOOP;
						--FCIS_14.4.0.0.0$HSBCHK_Sprint_38(4.4) :: Arsheya :: GLOBALTA-8312 :: 22-NOV-2021 :: Ends
						INSERT INTO UHStopCodeRestrictionTbl
						(
						 UnitHolderID,
						 StopCode,
						 StopAccountCode,
						 Reason,
						 EffectiveDate,
						 ReleaseDate
						)
						VALUES
						(
						 cUHIDCheckForDormancyCur.UnitHolderID,
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Starts
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Starts
						 /*(
							CASE 
								--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Starts
								--WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA') THEN tStopCode
								WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA','FMGUKTR','FMGSITR') THEN tStopCode
								--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Ends
								ELSE 'DORMANT'
							END
						 ),
						 --'DORMANT',
						 --tStopCode,*/
						 tStopCode,
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Ends
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Ends 
						 tStopAccountCode,
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Starts 
						--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Starts
						 /* (
							CASE 
								--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Starts
								--WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA') THEN tStopCode
								WHEN PKGGLOBAL.ModuleId IN ('AGYUKTR','AGYSCHGTA','FMGUKTR','FMGSITR') THEN tStopCode
								--FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.7 :: 29-AUG-2025 :: Ends
								ELSE 'DORMANT'
							END
						 ),
						 --'DORMANT',
						 --tStopCode,*/
						  tStopCode,
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Sujith :: Sprint 18.8.1 :: 28-Oct-2025 :: Ends
						 --FCIS_14.7.0.0.0$HSBCMINT :: GDTA-21879 :: Aditya Kapoor :: Sprint 18.5 :: 01-AUG-2025 :: Ends 
						 ipAppDate,
						 tHighDateValue
						);
					END IF;
					/*End Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check*/
				Else
					raise exp_inserthistoryrecs;
				End If;
	--Prashant@GSUPP PROD/5099 START 05-02-2015
				End If;
	--Prashant@GSUPP PROD/5099 End 05-02-2015
			end loop;
			DBG('Updating Stop Account Information for All Unitholders got Completed');
			spInsertResultTbl('I-SUCCESS','UnitHolderInfoTbl','Successfully Updated','SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20056);
		COMMIT;
	end loop;
	--Pavitra :: IFS-ORA388 :: FCIS 6.5.0.11.1HSBCHK :: CRF2562 :: 27-12-2011 :: End
 --Sandip@HSBC/UAT/3717
 else
		DBG('Logged in Moduleid is not an AFS SPECIFIC Module');
		spInsertResultTbl('I-SUCCESS','','Activity Completed-Client Code of the Logged in Module is not AFS','SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20056);
 End if;
 --Sandip@HSBC/UAT/3717

 COMMIT; /*Sathiss On 29-Jul-2016 For HSBC FCIS_12.1.0.1 - Wolf Check*/
 return;

exception
	when exp_no_data_Paramstbl then
		rollback to MarkUHDormancy;
		DBG('No Data Found in Paramstbl for the Paramcode - DORMANCYPERIOD');
		pkgErrorMessage := 'No Data Found in Paramstbl for the Paramcode - DORMANCYPERIOD';
		spInsertResultTbl('E-NODATA','PARAMSTBL',pkgErrorMessage,'PKGEODMISCACTIVITIES.SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20054);
		commit;
		return;
	when exp_oracle then
		rollback to MarkUHDormancy;
		DBG('In exception exp_oracle');
		DBG(sqlerrm);
		pkgErrorMessage := sqlerrm;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1::Issue33:: Sanjay Ajit :: 18-August-2016 :: Starts
		--spInsertResultTbl('E-SELECT','PARAMSTBL/PARAMALLOWEDOPERATIONSTBL',pkgErrorMessage,'PKGEODMISCACTIVITIES.SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20054);
		spInsertResultTbl('E-SELECT','PARAMSTBL/PARAMALLOWOPERATIONSTBL_CUSTOM',pkgErrorMessage,'PKGEODMISCACTIVITIES.SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20054);
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1::Issue33:: Sanjay Ajit :: 18-August-2016 :: Ends
		commit;
		return;
	when exp_nodata_paramallowopstbl then
		rollback to MarkUHDormancy;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1::Issue33:: Sanjay Ajit :: 18-August-2016 :: Starts
		/*
		DBG('No Data Found in Paramallowedoperationstbl for the Paramcode - RPOCODE and Paramvalue - DORMANT');
		pkgErrorMessage := 'No Data Found in Paramallowedoperationstbl for the Paramcode - RPOCODE and Paramvalue - DORMANT';
		spInsertResultTbl('E-NODATA','PARAMALLOWEDOPERATIONSTBL',pkgErrorMessage,'PKGEODMISCACTIVITIES.SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20054);
		*/
		DBG('No Data Found in Paramallowoperationstbl_custom for the Paramcode - RPOCODE and Paramvalue - DORMANT');
		pkgErrorMessage := 'No Data Found in Paramallowoperationstbl_custom for the Paramcode - RPOCODE and Paramvalue - DORMANT';
		spInsertResultTbl('E-NODATA','PARAMALLOWOPERATIONSTBL_CUSTOM',pkgErrorMessage,'PKGEODMISCACTIVITIES.SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20054);
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1::Issue33:: Sanjay Ajit :: 18-August-2016 :: Ends
		commit;
		return;
	when exp_inserthistoryrecs then
		rollback to MarkUHDormancy;
		DBG('Updation of Stop Account Info for the Unitholderid : '||cunitholderrec.unitholderid ||' has failed due to ');
		DBG(sqlerrm);
		spInsertResultTbl('E-INSERT',pkgErrorTable,pkgErrorMessage,'PKGEODMISCACTIVITIES.SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20043);
		commit;
		return;
	when others then
		rollback to MarkUHDormancy;
		DBG('In exception when others');
		DBG(sqlerrm);
		pkgErrorMessage := sqlerrm;
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1::Issue33:: Sanjay Ajit :: 18-August-2016 :: Starts
		--spInsertResultTbl('E-SELECT','PARAMSTBL/PARAMALLOWEDOPERATIONSTBL',pkgErrorMessage,'PKGEODMISCACTIVITIES.SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20054);
		spInsertResultTbl('E-SELECT','PARAMSTBL/PARAMALLOWOPERATIONSTBL_CUSTOM',pkgErrorMessage,'PKGEODMISCACTIVITIES.SPMARKUHFORDORMANCY_H_CUSTOM',ipkeystring,20054);
		--FCIS_12.1.0.0.0$HSBCHK_R1 :: ITR1::Issue33:: Sanjay Ajit :: 18-August-2016 :: Ends
		commit;
		return;
END SPMARKUHFORDORMANCY_H_CUSTOM;
/
