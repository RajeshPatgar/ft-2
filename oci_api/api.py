# import oci
# import os
# import json
# import sys

# compartment_id = "ocid1.compartment.oc1..aaaaaaaacqxr3j2qbhntidg2s32gb67lv7ydpbfkvcazqvnjfsaxj3vdxr7a"

# config = oci.config.from_file(file_location="config/config", profile_name="DEFAULT")
# endpoint = "https://inference.generativeai.uk-london-1.oci.oraclecloud.com"

# client = oci.generative_ai_inference.GenerativeAiInferenceClient(
#     config=config,
#     service_endpoint=endpoint,
#     retry_strategy=oci.retry.NoneRetryStrategy(),
#     timeout=(10, 240)
# )

# prompt = "Who are you?"
# content = oci.generative_ai_inference.models.TextContent(text=prompt)
# message = oci.generative_ai_inference.models.Message(role="USER", content=[content])

# chat_request = oci.generative_ai_inference.models.GenericChatRequest(
#     api_format=oci.generative_ai_inference.models.BaseChatRequest.API_FORMAT_GENERIC,
#     messages=[message],
#     max_tokens=4096,
#     temperature=0.5,
#     frequency_penalty=0,
#     presence_penalty=0,
#     top_p=0.75,
#     top_k=-1
# )

# chat_detail = oci.generative_ai_inference.models.ChatDetails(
#     serving_mode=oci.generative_ai_inference.models.OnDemandServingMode(
#         model_id="ocid1.generativeaimodel.oc1.uk-london-1.amaaaaaask7dceyach2dyu6g5w5ocnvbkto2g76wxitj3rpddplsqoxqh2lq"
#     ),
#     chat_request=chat_request,
#     compartment_id=compartment_id
# )

# response = client.chat(chat_detail)
# # print("response1::::", response)
# # print("response2::::", response.data)
# # print("response3::::", response.data.chat_response)
# print("response3::::", response.data.chat_response.choices[0].message.content[0].text)
'''
import oci
import os

# -----------------------------
# OCI Configuration
# -----------------------------
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
CONFIG_PATH = os.path.join(BASE_DIR, "config", "config")
KEY_PATH = os.path.join(BASE_DIR, "config", "oci_api_key.pem")

compartment_id = "ocid1.compartment.oc1..aaaaaaaacqxr3j2qbhntidg2s32gb67lv7ydpbfkvcazqvnjfsaxj3vdxr7a"
endpoint = "https://inference.generativeai.uk-london-1.oci.oraclecloud.com"

config = oci.config.from_file(file_location=CONFIG_PATH, profile_name="DEFAULT")
config["key_file"] = KEY_PATH

client = oci.generative_ai_inference.GenerativeAiInferenceClient(
    config=config,
    service_endpoint=endpoint,
    retry_strategy=oci.retry.NoneRetryStrategy(),
    timeout=(10, 240)
)

# -----------------------------
# Function to generate summary
# -----------------------------
'''
'''
def generate_summary(code_text: str) -> str:
    """
    Generates a short summary of PL/SQL code using OCI Generative AI Chat API.
    """
    from oci.generative_ai_inference.models import (
        TextContent, Message, GenericChatRequest,
        BaseChatRequest, ChatDetails, OnDemandServingMode
    )

    prompt = f"Summarize the following PL/SQL code in a few sentences:\n\n{code_text}"
    
    content = TextContent(text=prompt)
    message = Message(role="USER", content=[content])

    chat_request = GenericChatRequest(
        api_format=BaseChatRequest.API_FORMAT_GENERIC,
        messages=[message],
        max_tokens=4096,
        temperature=0.5,
        frequency_penalty=0,
        presence_penalty=0,
        top_p=0.75,
        top_k=-1
    )

    chat_detail = ChatDetails(
        serving_mode=OnDemandServingMode(
            model_id="ocid1.generativeaimodel.oc1.uk-london-1.amaaaaaask7dceyach2dyu6g5w5ocnvbkto2g76wxitj3rpddplsqoxqh2lq"
        ),
        chat_request=chat_request,
        compartment_id=compartment_id
    )

    response = client.chat(chat_detail)
    summary = response.data.chat_response.choices[0].message.content[0].text

    return summary

'''
import oci

# ---------------------------
# OCI Configuration
# ---------------------------
CONFIG_PATH = "oci_api/config/config"

compartment_id = "ocid1.compartment.oc1..aaaaaaaacqxr3j2qbhntidg2s32gb67lv7ydpbfkvcazqvnjfsaxj3vdxr7a"

config = oci.config.from_file(file_location=CONFIG_PATH, profile_name="DEFAULT")
endpoint = "https://inference.generativeai.uk-london-1.oci.oraclecloud.com"

client = oci.generative_ai_inference.GenerativeAiInferenceClient(
    config=config,
    service_endpoint=endpoint,
    retry_strategy=oci.retry.NoneRetryStrategy(),
    timeout=(10, 240)
)

# ---------------------------
# Function: Ask OCI LLM any question
# ---------------------------
def ask_question(prompt: str) -> str:
    """
    Sends a text prompt to OCI Generative AI and returns the generated answer.
    """
    content = oci.generative_ai_inference.models.TextContent(text=prompt)
    message = oci.generative_ai_inference.models.Message(role="USER", content=[content])

    chat_request = oci.generative_ai_inference.models.GenericChatRequest(
        api_format=oci.generative_ai_inference.models.BaseChatRequest.API_FORMAT_GENERIC,
        messages=[message],
        max_tokens=1024,
        temperature=0.5,
        frequency_penalty=0,
        presence_penalty=0,
        top_p=0.75,
        top_k=-1
    )

    chat_detail = oci.generative_ai_inference.models.ChatDetails(
        serving_mode=oci.generative_ai_inference.models.OnDemandServingMode(
            model_id="ocid1.generativeaimodel.oc1.uk-london-1.amaaaaaask7dceyach2dyu6g5w5ocnvbkto2g76wxitj3rpddplsqoxqh2lq"
        ),
        chat_request=chat_request,
        compartment_id=compartment_id
    )

    response = client.chat(chat_detail)
    return response.data.chat_response.choices[0].message.content[0].text
