CREATE OR REPLACE AND COMPILE JAVA SOURCE NAMED "spfmgosutils"
  As
	import java.io.*;
	import java.sql.*; 
	import java.io.File;
	import java.io.FileReader;
	import java.io.FileWriter;
	import java.security.AccessControlException;  
	//Khalandar@HSBCMINT/GLOBALTA-24290 Changes 09-Oct-2023 Start
	//Khalandar 19C changes
	import oracle.jdbc.*;
	//Khalandar@HSBCMINT/GLOBALTA-24290 Changes 09-Oct-2023 End
	
	public class spfmgosutils{
		private static File file;
		
		public static void getFileList(String directory) throws SQLException{
			  File path = new File(directory);
			  String[] list = path.list();
			  String element;	
			  
			  //Khalandar Khalandar@HSBCMINT/GLOBALTA-24290 Changes 09-Oct-2023 Start
			  //Khalandar 19C changes
			  Connection conn = DriverManager.getConnection("jdbc:default:connection:");
			  String sql = "INSERT INTO GTAP_OS_LIST_FILENAME(FILENAME) VALUES (?)";
			  //Khalandar@HSBCMINT/GLOBALTA-24290 Changes 09-Oct-2023 End
			  
			  for(int i = 0; i < list.length; i++)
				{
				  element = list[i];
				  //Khalandar@HSBCMINT/GLOBALTA-24290 Changes 09-Oct-2023 Start
				  //Khalandar 19C changes
				  //#sql {INSERT INTO GTAP_OS_LIST_FILENAME(FILENAME) VALUES (:element)};
				  {
						PreparedStatement pstmt = conn.prepareStatement(sql);
						pstmt.setString(1, element);
						pstmt.executeUpdate();
						pstmt.close();
				   }
				  //Khalandar@HSBCMINT/GLOBALTA-24290 Changes 09-Oct-2023 End
				}
			}
			
		public static void deleteDirectoryFiles(String file) {
				try {
					File directory = new File(file);
					File[] children = directory.listFiles();
					for (File child : children) {
						System.out.println(child.getAbsolutePath());
						if (child.exists()) {					
							if (child.delete()) {
							//System.out.printf("Directory '%s' is successfully deleted",directory.getAbsolutePath());
							} else {
							//System.out.printf("Failed to delete directory '%s' %n",directory.getAbsolutePath());
							}
						}
					}
				}
			  catch (Exception x) {				  
				// File permission problems are caught here.
				x.printStackTrace();
				}
			}			
	}
/