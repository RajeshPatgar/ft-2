create or replace PROCEDURE spfmgcloseuhaccount_custom
(ipKeyString  SpResultTbl.KeyString%TYPE
)

/*
------------------------------------------------------------------------------------------
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright @ 1995 - 2018  Oracle and/or its affiliates.  All rights reserved.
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
** Author: Jomson M
** Purpose: For updating the dormant UH Accounts 
------------------------------------------------------------------------------------------
*/

As
-- Cursor to hold all the unitholders who are not exempted from auto closure
CURSOR Cur_TypeNUnitHolder
IS
    SELECT uhs.unitholderid,uhs.stopcode,uhs.effectivedate,uh.amcid
	FROM uhstopcoderestrictiontbl uhs
    ,unitholdertbl uh 
    ,unitholdertbl_custom uhc 
    where exemptfromautoclosure=0 
    AND uh.typeclosed = 'N' 
    AND uh.auth_stat = 'A' 
    AND uhs.unitholderid=uh.unitholderid 
    AND uhs.unitholderid=uhc.unitholderid;

tgraceperiodforuhclosure     stopcodeactmastertbl_custom.graceperiodforuhclosure%TYPE;
tAppDate                     SYSPARAMTBL.DATETODAY%TYPE;

PROCEDURE Dbg(P_Msg Varchar2) Is
L_Msg Varchar2(32767);
BEGIN
    L_Msg  := 'spfmgcloseuhaccount_custom ==>' || P_Msg;
    Debug.Pr_Debug('UT', L_Msg);
END Dbg;

BEGIN
		Dbg('**In spfmgcloseuhaccount_custom**');
        SELECT datetoday
        INTO   tAppDate
        FROM   sysparamtbl;

		FOR RecUH IN Cur_TypeNUnitHolder
		LOOP
        BEGIN	--Thulasiram.s - 27-jul-2018 - FCIS_12.4.0.0.0$HSBCHK_R7 - IUT1#93 - Start - Handling EXCEPTION
			SELECT DISTINCT graceperiodforuhclosure
			INTO tgraceperiodforuhclosure
			FROM stopcodeactmastertbl_custom
			WHERE autouhclosure = 'Y' 
			AND auth_stat = 'A' 
			AND stopcode = recuh.stopcode
			AND entityid = recuh.amcid
			AND record_stat='O' AND entitytype='M';
		--Thulasiram.s - 27-jul-2018 - FCIS_12.4.0.0.0$HSBCHK_R7 - IUT1#93 - Start - Handling EXCEPTION
		EXCEPTION
			--Kamal@UAT/1220 Changes 08-SEP-20 Starts
			--tgraceperiodforuhclosure was once getting updated then for all records it was same value
			WHEN NO_DATA_FOUND THEN
				tgraceperiodforuhclosure := NULL;
				Dbg('RecUH.unitholderid :: '||RecUH.unitholderid);
				Dbg('recuh.stopcode-->'||recuh.stopcode);
				Dbg('recuh.amcid-->'||recuh.amcid);
			WHEN OTHERS THEN
				tgraceperiodforuhclosure := NULL;
				Dbg('RecUH.unitholderid :: '||RecUH.unitholderid);
			--Kamal@UAT/1220 Changes 08-SEP-20 Ends
				Dbg('recuh.stopcode-->'||recuh.stopcode);
				Dbg('recuh.amcid-->'||recuh.amcid);
				NULL;
		END;
		--Thulasiram.s - 27-jul-2018 - FCIS_12.4.0.0.0$HSBCHK_R7 - IUT1#93 - End - Handling EXCEPTION
            -- If the unitholder's account crosses the grace period then update all those accounts to status typeclosed='P'
            Dbg('**Outside Loop**');
            Dbg('**RecUH.effectivedate-->'||RecUH.effectivedate);
            Dbg('**STOP CODE-->'||recuh.stopcode);
            Dbg('**ENTITY ID-->'||recuh.amcid);
            Dbg('**tgraceperiodforuhclosure-->'||tgraceperiodforuhclosure);
			Dbg('RecUH.unitholderid :: '||RecUH.unitholderid);
            IF ((RecUH.effectivedate + tgraceperiodforuhclosure) <= tAppDate) THEN
                Dbg('**Inside Loop**');
                UPDATE 	UNITHOLDERTBL
				SET	typeclosed = 'P'	
				--Thulasiram.s - 27-jul-2018 - FCIS_12.4.0.0.0$HSBCHK_R7 - IUT1#93 - Start - Addition of Closure Remarks
				,CHANGEDATE = tAppDate
				,CHANGEREASON = 'Auto Closure of UH due to Expiry of  UH Closure Lag'
				,CHANGEDBY = 'SYSTEM'
				--Thulasiram.s - 27-jul-2018 - FCIS_12.4.0.0.0$HSBCHK_R7 - IUT1#93 - End - Addition of Closure Remarks
				--Sriram TAO#GDTA-15425 Starts 08-Aug-2025
				,CHECKER_ID = 'SYSTEM'
				,CHECKER_DT_STAMP = Fn_mntstamp
				--Sriram TAO#GDTA-15425 Ends 08-Aug-2025
				WHERE unitholderid = RecUH.unitholderid
				AND	auth_stat = 'A';
             END IF;
		END LOOP;

EXCEPTION
WHEN OTHERS THEN
	ROLLBACK;
	spInsertResultTbl ('E-SQLERR','','General exception ' || SUBSTR(SQLERRM,1,100),
						'spfmgcloseuhaccount_custom',ipKeystring, 20058);
	RETURN;
End spfmgcloseuhaccount_custom;
/