/**********************************************************************************
This source is part of the Oracle FLEXCUBE Investor Services Software System and is
copyrighted by Oracle Financial Services Software Limited.

All rights reserved.
No part of this work may be reproduced, stored in a retrieval system,
adopted or transmitted in any form or by any means, electronic, mechanical,
photographic, graphic, optic recording or otherwise, translated in any language
or computer language, without the prior written permission of
Oracle Financial Services Software Limited.

Oracle Financial Services Software Limited.
10-11, SDF I, SEEPZ, Andheri (East),
MUMBAI - 400 096.
INDIA

Copyright © 2015 by Oracle Financial Services Software Limited.
**  Last Modified By    :   
**  Last modified on    :   
**  Reason              :   
****************************************************************************/
CREATE OR REPLACE PROCEDURE SPSIACTIVEFROMPAUSE_CUSTOM(IPKEYSTRING IN VARCHAR2,
                                                       IPAPPDATE   IN SYSPARAMTBL.DATETODAY%TYPE) IS

  TERRORCODE SPRESULTTBL.ERRORCODE%TYPE := 'I-FAIL';
  TERRORMSG  SPRESULTTBL.DESCRIPTION%TYPE := NULL;

  PROCEDURE DBG(P_MSG VARCHAR2) IS
    L_MSG VARCHAR2(32767);
  BEGIN
    L_MSG := 'SPSIACTIVEFROMPAUSE_CUSTOM ==>' || P_MSG;
    DEBUG.PR_DEBUG('UT', L_MSG);
  END DBG;

BEGIN

  FOR EACHSI IN (SELECT *
                   FROM SIMASTERTBL A
                  WHERE SUSPENSIONEXPDATE <= IPAPPDATE
                    AND LATESTRULE = 1
                    AND A.SISTATUS = 'P') LOOP
  
    IF IPAPPDATE = EACHSI.RULEEFFECTIVEDATE THEN
      DBG('SKIP THIS RECORD SIID:: ' || EACHSI.SIID);
    ELSE
      BEGIN
        DBG('Insert into SIMASTERTBL_CUSTOM');
        INSERT INTO SIMASTERTBL_CUSTOM
          (SIID,
           ALLOWBACKTXN,
           SETTLEMENTDATEOPT,
           RULEEFFECTIVEDATE,
           CANCELLATIONDATE,
           SUSPENSIONSTARTDATE)
          (SELECT SIID,
                  ALLOWBACKTXN,
                  SETTLEMENTDATEOPT,
                  IPAPPDATE,
                  CANCELLATIONDATE,
                  SUSPENSIONSTARTDATE
             FROM SIMASTERTBL_CUSTOM
            WHERE SIID = EACHSI.SIID
              AND RULEEFFECTIVEDATE = EACHSI.RULEEFFECTIVEDATE);
      EXCEPTION
        WHEN OTHERS THEN
          DBG('Failed in insertion of SIMASTERTBL_CUSTOM' || EACHSI.SIID);
      END;
    END IF;
	
  END LOOP;
  TERRORCODE := 'I-SUCCESS';
  TERRORMSG  := 'SPSIACTIVEFROMPAUSE_CUSTOM completed';

  SPINSERTRESULTTBL(TERRORCODE,
                    'SIMASTERTBL',
                    TERRORMSG,
                    'SPSIACTIVEFROMPAUSE_CUSTOM',
                    IPKEYSTRING,
                    20056);

EXCEPTION
  WHEN OTHERS THEN
    TERRORCODE := 'I-FAIL';
    TERRORMSG  := 'SPSIACTIVEFROMPAUSE_CUSTOM -Exception ';
    SPINSERTRESULTTBL(TERRORCODE,
                      '',
                      SUBSTR(TERRORMSG || SQLERRM, 1, 255),
                      'SiActivefromPauseException',
                      IPKEYSTRING,
                      20054);
    COMMIT;
  
END SPSIACTIVEFROMPAUSE_CUSTOM;
/