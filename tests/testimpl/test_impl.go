package common

import (
	"context"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/Azure/azure-sdk-for-go/sdk/azcore"
	"github.com/Azure/azure-sdk-for-go/sdk/azcore/arm"
	"github.com/Azure/azure-sdk-for-go/sdk/azcore/cloud"
	"github.com/Azure/azure-sdk-for-go/sdk/azidentity"

	"github.com/Azure/azure-sdk-for-go/sdk/resourcemanager/deviceprovisioningservices/armdeviceprovisioningservices"
	"github.com/Azure/azure-sdk-for-go/sdk/resourcemanager/iothub/armiothub"
	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/launchbynttdata/lcaf-component-terratest/types"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestIothub(t *testing.T, ctx types.TestContext) {

	subscriptionID := os.Getenv("ARM_SUBSCRIPTION_ID")
	if len(subscriptionID) == 0 {
		t.Fatal("ARM_SUBSCRIPTION_ID is not set in the environment variables ")
	}

	credential, err := azidentity.NewDefaultAzureCredential(nil)
	if err != nil {
		t.Fatalf("Unable to get credentials: %e\n", err)
	}

	options := arm.ClientOptions{
		ClientOptions: azcore.ClientOptions{
			Cloud: cloud.AzurePublic,
		},
	}

	iothubClientFactory, err := armiothub.NewClientFactory(subscriptionID, credential, &options)

	if err != nil {
		t.Fatalf("Error creating device provisioning services client: %v", err)
	}

	resourceGroupName := terraform.Output(t, ctx.TerratestTerraformOptions(), "resource_group_name")

	t.Run("CheckIothubId", func(t *testing.T) {
		iothubName := terraform.Output(t, ctx.TerratestTerraformOptions(), "iothub_name")
		iothubId := terraform.Output(t, ctx.TerratestTerraformOptions(), "iothub_id")

		res, err := iothubClientFactory.NewResourceClient().Get(context.Background(), resourceGroupName, iothubName, nil)
		if err != nil {
			t.Fatalf("Error getting iothub object: %v", err)
		}

		assert.Equal(t, strings.ToLower(iothubId), strings.ToLower(*res.ID), "IoT Hub Id's do not match.")
	})

	t.Run("CheckIdentityBasedEventHubEndpointAndRoute", func(t *testing.T) {
		if filepath.Base(ctx.TerratestTerraformOptions().TerraformDir) != "complete" {
			t.Skip("identity-based Event Hub routing is configured only in the complete example")
		}
		iothubName := terraform.Output(t, ctx.TerratestTerraformOptions(), "iothub_name")
		res, err := iothubClientFactory.NewResourceClient().Get(context.Background(), resourceGroupName, iothubName, nil)
		require.NoError(t, err)
		require.NotNil(t, res.Properties)
		require.NotNil(t, res.Properties.Routing)
		require.NotNil(t, res.Properties.Routing.Endpoints)

		var endpoint *armiothub.RoutingEventHubProperties
		for _, candidate := range res.Properties.Routing.Endpoints.EventHubs {
			if candidate != nil && candidate.Name != nil && *candidate.Name == "eventhub1" {
				endpoint = candidate
				break
			}
		}
		require.NotNil(t, endpoint, "identity-based Event Hub endpoint eventhub1 was not found")
		require.NotNil(t, endpoint.AuthenticationType)
		assert.Equal(t, armiothub.AuthenticationTypeIdentityBased, *endpoint.AuthenticationType)
		require.NotNil(t, endpoint.EndpointURI)
		namespaceName := terraform.Output(t, ctx.TerratestTerraformOptions(), "eventhub_namespace_name")
		assert.Equal(t, "sb://"+namespaceName+".servicebus.windows.net/", *endpoint.EndpointURI)
		require.NotNil(t, endpoint.EntityPath)
		assert.Equal(t, "eventhub1", *endpoint.EntityPath)

		var route *armiothub.RouteProperties
		for _, candidate := range res.Properties.Routing.Routes {
			if candidate != nil && candidate.Name != nil && *candidate.Name == "eventhub1" {
				route = candidate
				break
			}
		}
		require.NotNil(t, route, "route eventhub1 was not found")
		require.NotNil(t, route.Source)
		assert.Equal(t, armiothub.RoutingSourceDeviceMessages, *route.Source)
		require.Len(t, route.EndpointNames, 1)
		require.NotNil(t, route.EndpointNames[0])
		assert.Equal(t, "eventhub1", *route.EndpointNames[0])
		require.NotNil(t, route.IsEnabled)
		assert.True(t, *route.IsEnabled)
	})

	dpsClientFactory, err := armdeviceprovisioningservices.NewClientFactory(subscriptionID, credential, &options)

	if err != nil {
		t.Fatalf("Error creating device provisioning services client: %v", err)
	}

	t.Run("CheckDeviceProvisioningServiceId", func(t *testing.T) {
		dpsName := terraform.Output(t, ctx.TerratestTerraformOptions(), "iothub_dps_name")
		dpsId := terraform.Output(t, ctx.TerratestTerraformOptions(), "iothub_dps_id")

		res, err := dpsClientFactory.NewIotDpsResourceClient().Get(context.Background(), dpsName, resourceGroupName, nil)
		if err != nil {
			t.Fatalf("Error getting device provisioning service name: %v", err)
		}

		assert.Equal(t, dpsId, *res.ID, "Device Provisioning Service Id's do not match.")
	})

}

// TestComposableIothubReadOnly is the readonly entry point required by
// lcaf-component-terratest's RunNonDestructiveTest (enforces TestComposable* prefix).
func TestComposableIothubReadOnly(t *testing.T, ctx types.TestContext) {
	TestIothub(t, ctx)
}
