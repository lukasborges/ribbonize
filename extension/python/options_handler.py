"""Handler of the Tools > Options > LibreOffice > Ribbon look page.

LibreOffice calls it when the page opens ("initialize") and when the dialog is
confirmed ("ok"). The work itself is done by the Basic library: IsEnabled, Enable
and Disable in Ribbonize.Activation.
"""

import uno
import unohelper
from com.sun.star.awt import XContainerWindowEventHandler
from com.sun.star.lang import XServiceInfo

IMPLEMENTATION_NAME = "org.ribbonize.extension.OptionsHandler"
CHECKBOX = "UseRibbonLook"


class OptionsHandler(unohelper.Base, XContainerWindowEventHandler, XServiceInfo):
    def __init__(self, context):
        self.context = context

    def callHandlerMethod(self, window, event, method):
        if method != "external_event":
            return False
        checkbox = window.getControl(CHECKBOX).getModel()
        if event in ("initialize", "back"):
            checkbox.State = 1 if self.basic("IsEnabled") else 0
        elif event == "ok":
            wanted = checkbox.State == 1
            if wanted != bool(self.basic("IsEnabled")):
                self.basic("Enable" if wanted else "Disable")
        return True

    def getSupportedMethodNames(self):
        return ("external_event",)

    def basic(self, name):
        factory = self.context.ServiceManager.createInstanceWithContext(
            "com.sun.star.script.provider.MasterScriptProviderFactory", self.context
        )
        script = factory.createScriptProvider("").getScript(
            f"vnd.sun.star.script:Ribbonize.Activation.{name}?language=Basic&location=application"
        )
        return script.invoke((), (), ())[0]

    def getImplementationName(self):
        return IMPLEMENTATION_NAME

    def supportsService(self, name):
        return name == IMPLEMENTATION_NAME

    def getSupportedServiceNames(self):
        return (IMPLEMENTATION_NAME,)


g_ImplementationHelper = unohelper.ImplementationHelper()
g_ImplementationHelper.addImplementation(OptionsHandler, IMPLEMENTATION_NAME, (IMPLEMENTATION_NAME,))
